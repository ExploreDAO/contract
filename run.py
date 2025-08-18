#!/usr/bin/env python3
"""
Script runner for ExploreDAO NFT Contract
Replaces npm scripts with Python commands
"""

import sys
import os
import subprocess
import argparse
from pathlib import Path

# Add current directory to Python path
sys.path.append(os.path.dirname(os.path.abspath(__file__)))

from config import ContractConfig

def run_command(command, description):
    """Run a command and handle errors"""
    print(f"🔄 {description}...")
    try:
        result = subprocess.run(command, shell=True, check=True, capture_output=True, text=True)
        print(f"✅ {description} completed successfully!")
        if result.stdout:
            print(result.stdout)
        return True
    except subprocess.CalledProcessError as e:
        print(f"❌ {description} failed!")
        if e.stderr:
            print(f"Error: {e.stderr}")
        return False

def compile_contracts():
    """Compile Solidity contracts"""
    print("🔨 Compiling Solidity contracts...")
    
    # Check if solc is installed
    try:
        subprocess.run(["solc", "--version"], check=True, capture_output=True)
    except (subprocess.CalledProcessError, FileNotFoundError):
        print("❌ Solidity compiler (solc) not found!")
        print("Please install solc or use a Docker container with solc")
        return False
    
    # Create artifacts directory if it doesn't exist
    artifacts_dir = Path(ContractConfig.get_paths()['artifacts'])
    artifacts_dir.mkdir(exist_ok=True)
    
    # Compile contracts
    contracts_dir = Path(ContractConfig.get_paths()['contracts'])
    for contract_file in contracts_dir.glob("*.sol"):
        print(f"Compiling {contract_file.name}...")
        output_dir = artifacts_dir / contract_file.stem
        
        # Run solc compilation
        cmd = f"solc --abi --bin {contract_file} -o {output_dir} --overwrite"
        if not run_command(cmd, f"Compiling {contract_file.name}"):
            return False
    
    print("✅ All contracts compiled successfully!")
    return True

def run_tests():
    """Run contract tests"""
    print("🧪 Running contract tests...")
    
    # Check if pytest is installed
    try:
        import pytest
    except ImportError:
        print("❌ pytest not found! Installing...")
        if not run_command("pip install pytest", "Installing pytest"):
            return False
    
    # Run tests
    test_dir = Path(ContractConfig.get_paths()['tests'])
    if test_dir.exists():
        cmd = f"python -m pytest {test_dir} -v"
    else:
        cmd = "python -m pytest test_nft_collection.py -v"
    
    return run_command(cmd, "Running tests")

def deploy_contract(network='localhost'):
    """Deploy contract to specified network"""
    print(f"🚀 Deploying contract to {network}...")
    
    # Validate environment
    errors = ContractConfig.validate_environment()
    if ContractConfig.is_testnet_or_mainnet(network) and errors:
        print("❌ Environment validation failed:")
        for error in errors:
            print(f"  - {error}")
        return False
    
    # Run deployment script
    cmd = f"python deploy.py --network {network}"
    return run_command(cmd, f"Deploying to {network}")

def verify_contract(network='testnet'):
    """Verify contract on Etherscan"""
    print(f"🔍 Verifying contract on Etherscan for {network}...")
    
    if not ContractConfig.ETHERSCAN_API_KEY:
        print("❌ ETHERSCAN_API_KEY not set!")
        return False
    
    # This would implement contract verification logic
    print("⚠️ Contract verification not fully implemented yet")
    print("You can manually verify your contract on Etherscan")
    return True

def setup_environment():
    """Setup development environment"""
    print("🔧 Setting up development environment...")
    
    # Install Python dependencies
    if not run_command("pip install -r requirements.txt", "Installing Python dependencies"):
        return False
    
    # Create necessary directories
    paths = ContractConfig.get_paths()
    for path_name, path_value in paths.items():
        Path(path_value).mkdir(exist_ok=True)
        print(f"✅ Created directory: {path_value}")
    
    # Check if web3 is available
    try:
        import web3
        print("✅ Web3 library available")
    except ImportError:
        print("❌ Web3 library not available")
        return False
    
    print("✅ Environment setup completed!")
    return True

def show_status():
    """Show project status"""
    print("📊 ExploreDAO NFT Contract - Project Status")
    print("=" * 50)
    
    # Contract info
    params = ContractConfig.get_contract_params()
    print(f"Contract Name: {params['name']}")
    print(f"Symbol: {params['symbol']}")
    print(f"Max Supply: {params['max_supply']:,}")
    print(f"Mint Price: {params['mint_price']} ETH")
    print(f"Max Per Address: {params['max_mint_per_address']}")
    
    # Environment status
    print("\nEnvironment Status:")
    errors = ContractConfig.validate_environment()
    if errors:
        print("❌ Issues found:")
        for error in errors:
            print(f"  - {error}")
    else:
        print("✅ Environment configured correctly")
    
    # File status
    print("\nFile Status:")
    contracts_dir = Path(ContractConfig.get_paths()['contracts'])
    if contracts_dir.exists() and list(contracts_dir.glob("*.sol")):
        print(f"✅ Solidity contracts found in {contracts_dir}")
    else:
        print(f"❌ No Solidity contracts found in {contracts_dir}")
    
    artifacts_dir = Path(ContractConfig.get_paths()['artifacts'])
    if artifacts_dir.exists() and list(artifacts_dir.rglob("*")):
        print(f"✅ Compiled artifacts found in {artifacts_dir}")
    else:
        print(f"❌ No compiled artifacts found in {artifacts_dir}")

def main():
    """Main entry point"""
    parser = argparse.ArgumentParser(description="ExploreDAO NFT Contract Script Runner")
    parser.add_argument('command', choices=[
        'compile', 'test', 'deploy', 'verify', 'setup', 'status'
    ], help='Command to run')
    parser.add_argument('--network', default='localhost', 
                       choices=['localhost', 'testnet', 'mainnet'],
                       help='Network for deployment/verification')
    
    args = parser.parse_args()
    
    print("🌍 ExploreDAO NFT Contract")
    print("=" * 30)
    
    if args.command == 'compile':
        compile_contracts()
    elif args.command == 'test':
        run_tests()
    elif args.command == 'deploy':
        deploy_contract(args.network)
    elif args.command == 'verify':
        verify_contract(args.network)
    elif args.command == 'setup':
        setup_environment()
    elif args.command == 'status':
        show_status()
    else:
        print(f"❌ Unknown command: {args.command}")
        sys.exit(1)

if __name__ == "__main__":
    main()
