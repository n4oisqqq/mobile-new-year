const { spawn } = require('child_process');
const path = require('path');

// We ignore arguments like 'start', '--tunnel', etc. passed by supervisor
// and force the environment for a standard React Web App

process.env.PORT = '3000';
process.env.BROWSER = 'none';
process.env.HOST = '0.0.0.0';

// Log for debugging
console.log('Shim: Starting Web App via Craco...');
console.log('Shim: Ignoring args:', process.argv.slice(2));

// Run craco start
const cmd = process.platform === 'win32' ? 'npx.cmd' : 'npx';
const child = spawn(cmd, ['craco', 'start'], { 
  stdio: 'inherit', 
  env: process.env,
  cwd: path.resolve(__dirname, '..')
});

child.on('error', (err) => {
  console.error('Shim: Failed to start process:', err);
});

child.on('exit', (code) => {
  console.log(`Shim: Process exited with code ${code}`);
  process.exit(code);
});
