const io = require('socket.io-client');
const socket = io('http://localhost:3000');

const swimmerIds = [
    'ESP32-01', 'ESP32-02', 'ESP32-03', 'ESP32-04', 'ESP32-05',
    'ESP32-06', 'ESP32-07', 'ESP32-08', 'ESP32-09', 'ESP32-10'
];

const swimmerNames = [
    'Michael Phelps', 'Katie Ledecky', 'Caeleb Dressel', 'Adam Peaty', 'Sarah Sjöström',
    'Kristóf Milák', 'Ariarne Titmus', 'Léon Marchand', 'Mollie O\'Callaghan', 'David Popovici'
];

console.log('--- SWIMLOGGER MOCK DATA GENERATOR ---');

socket.on('connect', () => {
    console.log('Connected to server. Simulating 10 swimmers...');
    
    // 1. All swimmers join and set their names
    swimmerIds.forEach((id, index) => {
        socket.emit('join', JSON.stringify({ type: 'swimmer', id: id }));
        socket.emit('rename_swimmer', JSON.stringify({ id: id, newName: swimmerNames[index] }));
    });

    // 2. Start Simulation Loop
    let elapsed = 0;
    setInterval(() => {
        elapsed += 100; // 100ms ticks
        
        swimmerIds.forEach((id) => {
            socket.emit('time_update', JSON.stringify({
                id: id,
                elapsed: elapsed,
                lap_elapsed: elapsed % 30000 // Reset lap every 30s
            }));

            // Simulate a lap every 30 seconds
            if (elapsed > 0 && elapsed % 30000 === 0) {
                socket.emit('lap_completed', JSON.stringify({
                    id: id,
                    lap: Math.floor(elapsed / 30000),
                    duration: 30000
                }));
            }
        });
    }, 100);

    // 3. Randomly start/stop sessions to test UI states
    swimmerIds.forEach((id) => {
        socket.emit('session_start', JSON.stringify({ id: id }));
    });
});

socket.on('disconnect', () => {
    console.log('Disconnected from server.');
});
