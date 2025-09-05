#!/usr/bin/env node

const { execSync } = require('child_process');
const path = require('path');

// Parse command line arguments
const args = process.argv.slice(2);
const networkArg = args.find(arg => arg.startsWith('--network'));
const network = networkArg ? networkArg.split('=')[1] || 'localhost' : 'localhost';

console.log(`🚀 Deploying Abstract DEX contracts to ${network}...`);

try {
  // Change to contracts directory
  const contractsDir = path.join(__dirname, '../../contracts');
  process.chdir(contractsDir);
  
  // Compile contracts first
  console.log('📦 Compiling contracts...');
  execSync('forge build', { stdio: 'inherit' });
  
  // Deploy contracts based on network
  console.log(`🔧 Deploying to ${network}...`);
  
  if (network === 'localhost') {
    // Local deployment using forge create (no need for running blockchain)
    console.log('📝 Deploying contracts using forge create...');
    execSync('forge script script/Deploy.s.sol --broadcast', { stdio: 'inherit' });
  } else if (network === 'testnet') {
    // Testnet deployment (Abstract testnet)
    execSync('forge script script/Deploy.s.sol --rpc-url $ABSTRACT_TESTNET_RPC --broadcast --verify', { stdio: 'inherit' });
  } else if (network === 'mainnet') {
    // Mainnet deployment
    execSync('forge script script/Deploy.s.sol --rpc-url $ABSTRACT_MAINNET_RPC --broadcast --verify', { stdio: 'inherit' });
  }
  
  console.log('✅ Deployment completed successfully!');
} catch (error) {
  console.error('❌ Deployment failed:', error.message);
  process.exit(1);
}