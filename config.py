#!/usr/bin/env python3
"""
Configuration file for ExploreDAO NFT Contract
Replaces hardhat.config.js with Python configuration
"""

import os
from dotenv import load_dotenv

# Load environment variables
load_dotenv()

class ContractConfig:
    """Configuration class for smart contract deployment and testing"""
    
    # Solidity version
    SOLIDITY_VERSION = "0.8.19"
    
    # Network configurations
    NETWORKS = {
        'hardhat': {
            'url': 'http://127.0.0.1:8545',
            'chain_id': 1337
        },
        'localhost': {
            'url': 'http://127.0.0.1:8545',
            'chain_id': 1337
        },
        'testnet': {
            'url': os.getenv('TESTNET_RPC_URL', ''),
            'chain_id': int(os.getenv('TESTNET_CHAIN_ID', '5')),  # Goerli
            'private_key': os.getenv('PRIVATE_KEY', '')
        },
        'mainnet': {
            'url': os.getenv('MAINNET_RPC_URL', ''),
            'chain_id': int(os.getenv('MAINNET_CHAIN_ID', '1')),  # Ethereum
            'private_key': os.getenv('PRIVATE_KEY', '')
        }
    }
    
    # Contract parameters
    CONTRACT_PARAMS = {
        'name': 'ExploreDAO Collection',
        'symbol': 'EXPLORE',
        'max_supply': 10000,  # 10,000 unique location-based NFTs
        'mint_price': 0.01,   # 0.01 ETH per NFT
        'max_mint_per_address': 5  # Maximum 5 NFTs per wallet
    }
    
    # Paths
    PATHS = {
        'contracts': './contracts',
        'tests': './tests',
        'artifacts': './artifacts',
        'cache': './cache'
    }
    
    # Gas settings
    GAS_SETTINGS = {
        'default_gas': 2000000,
        'gas_price_multiplier': 1.1
    }
    
    # Etherscan verification (for testnet/mainnet)
    ETHERSCAN_API_KEY = os.getenv('ETHERSCAN_API_KEY', '')
    
    @classmethod
    def get_network_config(cls, network_name):
        """Get configuration for a specific network"""
        return cls.NETWORKS.get(network_name, cls.NETWORKS['hardhat'])
    
    @classmethod
    def get_contract_params(cls):
        """Get contract deployment parameters"""
        return cls.CONTRACT_PARAMS
    
    @classmethod
    def get_paths(cls):
        """Get project paths"""
        return cls.PATHS
    
    @classmethod
    def get_gas_settings(cls):
        """Get gas settings"""
        return cls.GAS_SETTINGS
    
    @classmethod
    def is_testnet_or_mainnet(cls, network_name):
        """Check if network is testnet or mainnet"""
        return network_name in ['testnet', 'mainnet']
    
    @classmethod
    def validate_environment(cls):
        """Validate environment variables for deployment"""
        errors = []
        
        # Check required environment variables for testnet/mainnet
        if os.getenv('PRIVATE_KEY') is None:
            errors.append("PRIVATE_KEY environment variable is required")
        
        if os.getenv('TESTNET_RPC_URL') is None and os.getenv('MAINNET_RPC_URL') is None:
            errors.append("Either TESTNET_RPC_URL or MAINNET_RPC_URL is required")
        
        if os.getenv('ETHERSCAN_API_KEY') is None:
            errors.append("ETHERSCAN_API_KEY is recommended for contract verification")
        
        return errors

# Environment validation
if __name__ == "__main__":
    errors = ContractConfig.validate_environment()
    if errors:
        print("Configuration errors found:")
        for error in errors:
            print(f"  - {error}")
    else:
        print("Configuration is valid!")
        print(f"Contract: {ContractConfig.get_contract_params()['name']}")
        print(f"Symbol: {ContractConfig.get_contract_params()['symbol']}")
        print(f"Max Supply: {ContractConfig.get_contract_params()['max_supply']}")
        print(f"Mint Price: {ContractConfig.get_contract_params()['mint_price']} ETH")
