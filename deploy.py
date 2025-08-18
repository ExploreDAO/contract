#!/usr/bin/env python3
"""
Deploy script for ExploreDAO NFT Collection
"""

import os
import json
import argparse
from web3 import Web3
from eth_account import Account
from dotenv import load_dotenv

# Load environment variables
load_dotenv()

# Import configuration
try:
    from config import ContractConfig
except ImportError:
    print("❌ config.py not found! Please run 'python run.py setup' first.")
    exit(1)

def deploy_contract(network_name='localhost'):
    """Deploy the ExploreDAO NFT Collection contract"""
    
    # Get configuration
    config = ContractConfig.get_network_config(network_name)
    contract_params = ContractConfig.get_contract_params()
    gas_settings = ContractConfig.get_gas_settings()
    
    print(f"🚀 Deploying ExploreDAO NFT Collection to {network_name}...")
    print(f"Contract: {contract_params['name']}")
    print(f"Symbol: {contract_params['symbol']}")
    print(f"Max Supply: {contract_params['max_supply']:,}")
    print(f"Mint Price: {contract_params['mint_price']} ETH")
    print(f"Max Mint Per Address: {contract_params['max_mint_per_address']}")
    
    # Get network configuration
    rpc_url = config['url']
    private_key = config['private_key']
    
    if not rpc_url:
        print(f"❌ Error: RPC URL not found for network {network_name}")
        return False
    
    if ContractConfig.is_testnet_or_mainnet(network_name) and not private_key:
        print(f"❌ Error: Private key required for {network_name} deployment")
        return False
    
    # Connect to web3
    try:
        w3 = Web3(Web3.HTTPProvider(rpc_url))
        
        if not w3.is_connected():
            print(f"❌ Error: Failed to connect to {network_name}")
            return False
            
        print(f"✅ Connected to {network_name} at {rpc_url}")
        
    except Exception as e:
        print(f"❌ Error connecting to network: {e}")
        return False
    
    # Get account
    if private_key:
        account = Account.from_key(private_key)
    else:
        # Use default account for local development
        account = Account.create()
        print(f"⚠️ Using generated account for local development: {account.address}")
    
    print(f"📝 Deploying from address: {account.address}")
    
    # Check account balance
    try:
        balance = w3.eth.get_balance(account.address)
        balance_eth = Web3.from_wei(balance, 'ether')
        print(f"💰 Account balance: {balance_eth:.4f} ETH")
        
        if balance_eth < 0.01:
            print("⚠️ Warning: Low balance for deployment")
            
    except Exception as e:
        print(f"⚠️ Could not check balance: {e}")
    
    # Load contract ABI and bytecode
    contract_abi, contract_bytecode = load_contract_artifacts()
    if not contract_abi or not contract_bytecode:
        print("❌ Error: Could not load contract artifacts")
        print("Please run 'python run.py compile' first")
        return False
    
    try:
        # Create contract instance
        contract = w3.eth.contract(abi=contract_abi, bytecode=contract_bytecode)
        
        # Build transaction
        transaction = contract.constructor(
            contract_params['name'],
            contract_params['symbol'],
            contract_params['max_supply'],
            Web3.to_wei(contract_params['mint_price'], 'ether'),
            contract_params['max_mint_per_address']
        ).build_transaction({
            'from': account.address,
            'nonce': w3.eth.get_transaction_count(account.address),
            'gas': gas_settings['default_gas'],
            'gasPrice': int(w3.eth.gas_price * gas_settings['gas_price_multiplier'])
        })
        
        print(f"⛽ Gas limit: {transaction['gas']:,}")
        print(f"⛽ Gas price: {Web3.from_wei(transaction['gasPrice'], 'gwei'):.2f} Gwei")
        
        # Sign transaction
        signed_txn = w3.eth.account.sign_transaction(transaction, private_key or account.key)
        
        # Send transaction
        print("📤 Sending deployment transaction...")
        tx_hash = w3.eth.send_raw_transaction(signed_txn.rawTransaction)
        print(f"✅ Transaction sent: {tx_hash.hex()}")
        
        # Wait for transaction receipt
        print("⏳ Waiting for transaction confirmation...")
        tx_receipt = w3.eth.wait_for_transaction_receipt(tx_hash)
        
        if tx_receipt.status == 1:
            contract_address = tx_receipt.contractAddress
            print(f"🎉 ExploreDAO NFT Collection deployed successfully!")
            print(f"📍 Contract Address: {contract_address}")
            print(f"🔗 Transaction: {tx_hash.hex()}")
            print(f"⛽ Gas Used: {tx_receipt.gasUsed:,}")
            
            # Save deployment info
            deployment_info = {
                'contract_address': contract_address,
                'network': network_name,
                'deployer': account.address,
                'deployment_tx': tx_hash.hex(),
                'block_number': tx_receipt.blockNumber,
                'gas_used': tx_receipt.gasUsed,
                'contract_params': contract_params,
                'deployed_at': w3.eth.get_block(tx_receipt.blockNumber).timestamp
            }
            
            save_deployment_info(deployment_info)
            
            # Verify contract if possible
            if ContractConfig.is_testnet_or_mainnet(network_name):
                print("\n🔍 Contract verification:")
                print("To verify your contract on Etherscan:")
                print(f"1. Go to https://etherscan.io/address/{contract_address}")
                print("2. Click 'Contract' tab")
                print("3. Click 'Verify and Publish'")
                print("4. Use the following constructor arguments:")
                print(f"   - Name: {contract_params['name']}")
                print(f"   - Symbol: {contract_params['symbol']}")
                print(f"   - Max Supply: {contract_params['max_supply']}")
                print(f"   - Mint Price: {Web3.to_wei(contract_params['mint_price'], 'ether')}")
                print(f"   - Max Mint Per Address: {contract_params['max_mint_per_address']}")
            
            return True
            
        else:
            print("❌ Contract deployment failed!")
            return False
            
    except Exception as e:
        print(f"❌ Deployment error: {e}")
        return False

def load_contract_artifacts():
    """Load contract ABI and bytecode from compiled artifacts"""
    try:
        # Try to load from artifacts directory
        artifacts_dir = ContractConfig.get_paths()['artifacts']
        contract_name = 'NFTCollection'
        
        # Look for ABI file
        abi_file = os.path.join(artifacts_dir, contract_name, f'{contract_name}.abi')
        bin_file = os.path.join(artifacts_dir, contract_name, f'{contract_name}.bin')
        
        if os.path.exists(abi_file) and os.path.exists(bin_file):
            with open(abi_file, 'r') as f:
                contract_abi = json.load(f)
            
            with open(bin_file, 'r') as f:
                contract_bytecode = f.read().strip()
            
            print(f"✅ Loaded contract artifacts from {artifacts_dir}")
            return contract_abi, contract_bytecode
        
        # Fallback: try to load from contract_abi.json
        abi_file_fallback = 'contract_abi.json'
        if os.path.exists(abi_file_fallback):
            with open(abi_file_fallback, 'r') as f:
                contract_abi = json.load(f)
            
            # For now, return empty bytecode (would need actual compiled contract)
            print("⚠️ Using fallback ABI (bytecode not available)")
            return contract_abi, "0x"
        
        return None, None
        
    except Exception as e:
        print(f"❌ Error loading contract artifacts: {e}")
        return None, None

def save_deployment_info(deployment_info):
    """Save deployment information to file"""
    try:
        filename = f"deployment_{deployment_info['network']}_{deployment_info['deployed_at']}.json"
        
        with open(filename, 'w') as f:
            json.dump(deployment_info, f, indent=2)
        
        print(f"📁 Deployment info saved to {filename}")
        
    except Exception as e:
        print(f"⚠️ Could not save deployment info: {e}")

def main():
    """Main entry point"""
    parser = argparse.ArgumentParser(description="Deploy ExploreDAO NFT Collection")
    parser.add_argument('--network', default='localhost', 
                       choices=['localhost', 'testnet', 'mainnet'],
                       help='Network to deploy to (default: localhost)')
    
    args = parser.parse_args()
    
    # Validate environment
    if ContractConfig.is_testnet_or_mainnet(args.network):
        errors = ContractConfig.validate_environment()
        if errors:
            print("❌ Environment validation failed:")
            for error in errors:
                print(f"  - {error}")
            print("\nPlease set the required environment variables and try again.")
            return
    
    # Deploy contract
    success = deploy_contract(args.network)
    
    if success:
        print("\n🎊 Deployment completed successfully!")
        print("🌍 Your ExploreDAO NFT Collection is now live!")
    else:
        print("\n💥 Deployment failed!")
        sys.exit(1)

if __name__ == "__main__":
    main()
