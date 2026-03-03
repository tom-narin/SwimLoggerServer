/**
 * @file server.js
 * @brief SwimLogger Pro Backend Server
 * 
 * Responsibilities:
 * - Handle Socket.IO connections from ESP32s and Web Dashboards
 * - Track real-time swimmer state and lap data
 * - Automatically save session data to JSON files
 * - Manage session history and renaming
 */

const express = require('express');
const http = require('http');
const { Server } = require('socket.io');
const path = require('path');
const fs = require('fs');

const app = express();
const server = http.createServer(app);
const io = new Server(server, {
    cors: { origin: "*" }
});

// Ensure directory for saved sessions exists
const SESSIONS_DIR = path.join(__dirname, 'saved_sessions');
if (!fs.existsSync(SESSIONS_DIR)) {
    fs.mkdirSync(SESSIONS_DIR);
}

app.use(express.static(path.join(__dirname, 'public')));

let swimmers = {}; // Stores active state for each swimmer
let swimmerNames = {}; // Maps ID to Name for persistence
let sessions = []; // Historical sessions storage
let laneMapping = {}; // Maps laneNumber (1-10) to swimmerId

/**
 * Safely parses incoming data from ESP32 (handles both JSON and objects)
 */
const getPayload = (data) => {
    if (typeof data === 'object') return data;
    try {
        return JSON.parse(data);
    } catch (e) {
        console.error("Failed to parse payload:", data);
        return null;
    }
};

io.on('connection', (socket) => {
    console.log('New connection:', socket.id);

    // Initial Join Event (from ESP32 or Dashboard)
    socket.on('join', (data) => {
        const payload = getPayload(data);
        if (payload && payload.type === 'swimmer') {
            console.log(`Swimmer connected: ${payload.id}`);
            
            // Re-use existing swimmer data if they reconnect
            if (!swimmers[payload.id]) {
                swimmers[payload.id] = {
                    id: payload.id,
                    socketId: socket.id, // Store current socket ID
                    name: swimmerNames[payload.id] || payload.id,
                    status: 'CONNECTED',
                    laps: [],
                    startTime: null,
                    totalTime: 0,
                    currentLapTime: 0,
                    lastUpdate: Date.now()
                };
            } else {
                swimmers[payload.id].socketId = socket.id; // Update socket ID
                swimmers[payload.id].status = 'CONNECTED';
                swimmers[payload.id].name = swimmerNames[payload.id] || payload.id;
                swimmers[payload.id].lastUpdate = Date.now();
            }
            
            // Sync Device Clock with Server Clock
            io.to(socket.id).emit('sync_clock', { serverTime: Date.now() });
            
            io.emit('update_all', { swimmers, laneMapping });
            io.emit('update_history', sessions);
        } else if (payload && payload.type === 'dashboard') {
            // Send current state to a newly opened dashboard
            socket.emit('update_all', { swimmers, laneMapping });
            socket.emit('update_history', sessions);
        }
    });

    // Assign Device to Lane
    socket.on('assign_lane', (data) => {
        const payload = getPayload(data); // { laneNumber, swimmerId }
        if (payload && payload.laneNumber) {
            if (payload.swimmerId === 'unassign') {
                delete laneMapping[payload.laneNumber];
            } else {
                laneMapping[payload.laneNumber] = payload.swimmerId;
            }
            io.emit('update_all', { swimmers, laneMapping });
        }
    });

    // Forward Web Commands to ESP32
    socket.on('web_start', (data) => {
        const payload = getPayload(data);
        if (payload && swimmers[payload.id]) {
            io.to(swimmers[payload.id].socketId).emit('cmd_start', {});
        }
    });

    socket.on('web_lap', (data) => {
        const payload = getPayload(data);
        if (payload && swimmers[payload.id]) {
            io.to(swimmers[payload.id].socketId).emit('cmd_lap', {});
        }
    });

    socket.on('web_stop', (data) => {
        const payload = getPayload(data);
        if (payload && swimmers[payload.id]) {
            io.to(swimmers[payload.id].socketId).emit('cmd_stop', {});
        }
    });

    socket.on('web_reset', (data) => {
        const payload = getPayload(data);
        if (payload && swimmers[payload.id]) {
            io.to(swimmers[payload.id].socketId).emit('cmd_reset', {});
        }
    });

    // Rename Swimmer (from Dashboard)
    socket.on('rename_swimmer', (data) => {
        const payload = getPayload(data); // { id, newName }
        if (payload && payload.id && payload.newName) {
            swimmerNames[payload.id] = payload.newName;
            if (swimmers[payload.id]) {
                swimmers[payload.id].name = payload.newName;
                swimmers[payload.id].lastUpdate = Date.now(); // Refresh to keep online
            }
            io.emit('update_all', { swimmers, laneMapping });
        }
    });

    // Archive & Save Session (from Dashboard)
    socket.on('save_session', (data) => {
        const payload = getPayload(data); // { sessionName }
        const sessionTitle = payload.sessionName || "Unnamed Session";
        const timestamp = new Date().toISOString().replace(/[:.]/g, '-').slice(0, 19);
        
        const sessionRecord = {
            name: sessionTitle,
            date: new Date().toISOString(),
            data: JSON.parse(JSON.stringify(swimmers))
        };
        sessions.push(sessionRecord);

        // Save individual JSON files for each swimmer
        try {
            Object.keys(swimmers).forEach(id => {
                const s = swimmers[id];
                if (s.laps.length > 0 || s.totalTime > 0) {
                    const safeName = (s.name || id).replace(/[^a-z0-9]/gi, '_');
                    const safeSession = sessionTitle.replace(/[^a-z0-9]/gi, '_');
                    const fileName = `${safeName}-${safeSession}-${timestamp}.json`;
                    const filePath = path.join(SESSIONS_DIR, fileName);
                    
                    const fileData = {
                        swimmerId: id,
                        swimmerName: s.name || id,
                        sessionName: sessionTitle,
                        date: sessionRecord.date,
                        totalTime: s.totalTime,
                        laps: s.laps
                    };

                    fs.writeFileSync(filePath, JSON.stringify(fileData, null, 2));
                    console.log(`>>> Saved session file: ${fileName}`);
                }
            });
        } catch (err) {
            console.error("Critical error saving session files:", err);
        }
        
        // Reset state for new session
        Object.keys(swimmers).forEach(id => {
            swimmers[id].laps = [];
            swimmers[id].totalTime = 0;
            swimmers[id].currentLapTime = 0; // Reset this too
            swimmers[id].status = 'CONNECTED';
            swimmers[id].startTime = null;
            swimmers[id].lastUpdate = Date.now();
        });
        
        io.emit('update_all', { swimmers, laneMapping });
        io.emit('update_history', sessions);
    });

    // SERVER-SIDE TIMER FOR MANUAL DEVICES
    setInterval(() => {
        let changed = false;
        const now = Date.now();
        Object.keys(swimmers).forEach(id => {
            if (id.startsWith('Manual-') && swimmers[id].status === 'RUNNING') {
                swimmers[id].totalTime = now - swimmers[id].startTime;
                swimmers[id].currentLapTime = now - (swimmers[id].lastLapTime || swimmers[id].startTime);
                swimmers[id].lastUpdate = now;
                changed = true;
            }
        });
        if (changed) {
            io.emit('update_all', { swimmers, laneMapping });
        }
    }, 1000); // Sync every second

    // Edit Historical Session Name
    socket.on('rename_session', (data) => {
        const payload = getPayload(data); // { index, newName }
        if (payload && sessions[payload.index]) {
            sessions[payload.index].name = payload.newName;
            io.emit('update_history', sessions);
        }
    });

    // Session Start (from ESP32)
    socket.on('session_start', (data) => {
        const payload = getPayload(data);
        if (payload && swimmers[payload.id]) {
            swimmers[payload.id].status = 'RUNNING';
            // Sync with current server wall-clock time
            swimmers[payload.id].startTime = Date.now(); 
            swimmers[payload.id].totalTime = 0;
            swimmers[payload.id].currentLapTime = 0;
            swimmers[payload.id].laps = [];
            swimmers[payload.id].lastUpdate = Date.now();
            io.emit('update_all', { swimmers, laneMapping });
        }
    });

    // 1-Second Time Sync (from ESP32)
    socket.on('time_update', (data) => {
        const payload = getPayload(data);
        if (payload && swimmers[payload.id]) {
            swimmers[payload.id].totalTime = payload.elapsed;
            swimmers[payload.id].currentLapTime = payload.lap_elapsed;
            swimmers[payload.id].lastUpdate = Date.now();
            io.emit('update_all', { swimmers, laneMapping });
        }
    });

    // Lap Completion (from ESP32)
    socket.on('lap_completed', (data) => {
        const payload = getPayload(data);
        if (payload && swimmers[payload.id]) {
            swimmers[payload.id].laps.push({
                lap: payload.lap,
                duration: payload.duration
            });
            swimmers[payload.id].lastUpdate = Date.now();
            io.emit('update_all', { swimmers, laneMapping });
        }
    });

    // Session Stop (from ESP32)
    socket.on('session_stop', (data) => {
        const payload = getPayload(data);
        if (payload && swimmers[payload.id]) {
            if (payload.total === 0) {
                // RESET MODE
                swimmers[payload.id].status = 'CONNECTED';
                swimmers[payload.id].totalTime = 0;
                swimmers[payload.id].currentLapTime = 0;
                swimmers[payload.id].laps = [];
                swimmers[payload.id].startTime = null;
            } else {
                // NORMAL STOP MODE
                swimmers[payload.id].status = 'STOPPED';
                swimmers[payload.id].totalTime = payload.total;
                
                if (swimmers[payload.id].laps.length > 0) {
                    swimmers[payload.id].currentLapTime = swimmers[payload.id].laps[swimmers[payload.id].laps.length - 1].duration;
                }
            }
            swimmers[payload.id].lastUpdate = Date.now();
            io.emit('update_all', { swimmers, laneMapping });
        }
    });

    socket.on('disconnect', () => {
        console.log('User disconnected');
    });
});

const PORT = 3000;
const os = require('os');

server.listen(PORT, '0.0.0.0', () => {
    const interfaces = os.networkInterfaces();
    console.log(`\x1b[32m[SERVER] SwimLogger running on port ${PORT}\x1b[0m`);
    
    Object.keys(interfaces).forEach((name) => {
        interfaces[name].forEach((iface) => {
            if (iface.family === 'IPv4' && !iface.internal) {
                console.log(`\x1b[36m[IP] Connect your device to: http://${iface.address}:${PORT}\x1b[0m`);
            }
        });
    });
    
    console.log(`\x1b[33m[LOCAL] Web Dashboard: http://localhost:${PORT}\x1b[0m`);
});
