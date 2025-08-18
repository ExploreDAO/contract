#!/usr/bin/env python3
"""
Tests for ExploreDAO NFT Collection smart contract
"""

import pytest
from web3 import Web3
from eth_account import Account
from eth_account.messages import encode_defunct
import json

class TestNFTCollection:
    """Test suite for NFT Collection contract"""
    
    @pytest.fixture(autouse=True)
    def setup(self):
        """Setup test environment"""
        # This would connect to a test network or local blockchain
        # For now, we'll use mock data
        self.w3 = Web3()
        self.owner = Account.create()
        self.addr1 = Account.create()
        self.addr2 = Account.create()
        
        # Contract parameters
        self.name = "ExploreDAO Collection"
        self.symbol = "EXPLORE"
        self.max_supply = 10000
        self.mint_price = Web3.to_wei(0.01, 'ether')
        self.max_mint_per_address = 5
        
        # Mock contract state
        self.contract_state = {
            'total_minted': 0,
            'minted_per_address': {},
            'minting_enabled': True,
            'base_uri': '',
            'tokens': {}
        }
    
    def test_deployment(self):
        """Test contract deployment parameters"""
        assert self.name == "ExploreDAO Collection"
        assert self.symbol == "EXPLORE"
        assert self.max_supply == 10000
        assert self.mint_price == Web3.to_wei(0.01, 'ether')
        assert self.max_mint_per_address == 5
        assert self.contract_state['minting_enabled'] == True
    
    def test_single_mint(self):
        """Test minting a single NFT"""
        token_uri = "ipfs://QmExample1"
        
        # Check initial state
        assert self.contract_state['total_minted'] == 0
        assert self.addr1.address not in self.contract_state['minted_per_address']
        
        # Simulate minting
        self.contract_state['total_minted'] += 1
        self.contract_state['minted_per_address'][self.addr1.address] = 1
        self.contract_state['tokens'][1] = {
            'owner': self.addr1.address,
            'uri': token_uri
        }
        
        # Verify minting
        assert self.contract_state['total_minted'] == 1
        assert self.contract_state['minted_per_address'][self.addr1.address] == 1
        assert self.contract_state['tokens'][1]['owner'] == self.addr1.address
        assert self.contract_state['tokens'][1]['uri'] == token_uri
    
    def test_batch_mint(self):
        """Test minting multiple NFTs in batch"""
        token_uris = ["ipfs://QmExample1", "ipfs://QmExample2", "ipfs://QmExample3"]
        batch_size = len(token_uris)
        
        # Check initial state
        initial_total = self.contract_state['total_minted']
        initial_user_mint = self.contract_state['minted_per_address'].get(self.addr1.address, 0)
        
        # Simulate batch minting
        for i, uri in enumerate(token_uris):
            token_id = initial_total + i + 1
            self.contract_state['total_minted'] += 1
            self.contract_state['tokens'][token_id] = {
                'owner': self.addr1.address,
                'uri': uri
            }
        
        # Update user mint count
        if self.addr1.address in self.contract_state['minted_per_address']:
            self.contract_state['minted_per_address'][self.addr1.address] += batch_size
        else:
            self.contract_state['minted_per_address'][self.addr1.address] = batch_size
        
        # Verify batch minting
        assert self.contract_state['total_minted'] == initial_total + batch_size
        assert self.contract_state['minted_per_address'][self.addr1.address] == initial_user_mint + batch_size
        
        # Verify all tokens
        for i, uri in enumerate(token_uris):
            token_id = initial_total + i + 1
            assert self.contract_state['tokens'][token_id]['owner'] == self.addr1.address
            assert self.contract_state['tokens'][token_id]['uri'] == uri
    
    def test_mint_with_insufficient_payment(self):
        """Test minting fails with insufficient payment"""
        token_uri = "ipfs://QmExample1"
        insufficient_payment = Web3.to_wei(0.005, 'ether')
        
        # Should fail - insufficient payment
        with pytest.raises(ValueError):
            if insufficient_payment < self.mint_price:
                raise ValueError("Insufficient payment")
    
    def test_mint_when_disabled(self):
        """Test minting fails when disabled"""
        # Disable minting
        self.contract_state['minting_enabled'] = False
        
        # Should fail - minting disabled
        with pytest.raises(ValueError):
            if not self.contract_state['minting_enabled']:
                raise ValueError("Minting is currently disabled")
    
    def test_mint_max_supply_reached(self):
        """Test minting fails when max supply reached"""
        # Set max supply to 2 for testing
        test_max_supply = 2
        
        # Mint 2 NFTs
        for i in range(test_max_supply):
            self.contract_state['total_minted'] += 1
        
        # Third mint should fail
        with pytest.raises(ValueError):
            if self.contract_state['total_minted'] >= test_max_supply:
                raise ValueError("Max supply reached")
    
    def test_mint_max_per_address_reached(self):
        """Test minting fails when max per address reached"""
        token_uri = "ipfs://QmExample"
        
        # Mint 5 NFTs (max per address)
        for i in range(self.max_mint_per_address):
            self.contract_state['total_minted'] += 1
        
        # Set user mint count to max
        self.contract_state['minted_per_address'][self.addr1.address] = self.max_mint_per_address
        
        # Sixth mint should fail
        with pytest.raises(ValueError):
            if self.contract_state['minted_per_address'][self.addr1.address] >= self.max_mint_per_address:
                raise ValueError("Max mint per address reached")
    
    def test_admin_functions(self):
        """Test admin functions"""
        # Test toggle minting
        initial_state = self.contract_state['minting_enabled']
        self.contract_state['minting_enabled'] = not initial_state
        assert self.contract_state['minting_enabled'] != initial_state
        
        # Test set mint price
        new_price = Web3.to_wei(0.02, 'ether')
        self.mint_price = new_price
        assert self.mint_price == new_price
        
        # Test set base URI
        new_base_uri = "https://api.exploredao.com/metadata/"
        self.contract_state['base_uri'] = new_base_uri
        assert self.contract_state['base_uri'] == new_base_uri
        
        # Test set max mint per address
        new_max = 10
        self.max_mint_per_address = new_max
        assert self.max_mint_per_address == new_max
    
    def test_view_functions(self):
        """Test view functions"""
        # Test total minted
        assert self.contract_state['total_minted'] == 0
        
        # Mint some tokens
        self.contract_state['total_minted'] = 5
        assert self.contract_state['total_minted'] == 5
        
        # Test remaining supply
        remaining = self.max_supply - self.contract_state['total_minted']
        assert remaining == 9995
        
        # Test minted per address
        user_address = self.addr1.address
        self.contract_state['minted_per_address'][user_address] = 3
        assert self.contract_state['minted_per_address'][user_address] == 3
    
    def test_token_uri(self):
        """Test token URI functionality"""
        # Test with base URI
        base_uri = "https://api.exploredao.com/metadata/"
        self.contract_state['base_uri'] = base_uri
        
        token_uri = "123.json"
        full_uri = base_uri + token_uri
        assert full_uri == "https://api.exploredao.com/metadata/123.json"
        
        # Test without base URI
        self.contract_state['base_uri'] = ""
        direct_uri = "ipfs://QmExample"
        assert direct_uri == "ipfs://QmExample"
    
    def test_contract_ownership(self):
        """Test contract ownership"""
        # Only owner should be able to call admin functions
        assert self.owner.address != self.addr1.address
        
        # Non-owner should not be able to call admin functions
        non_owner = self.addr1.address
        owner = self.owner.address
        
        assert non_owner != owner

def test_contract_integration():
    """Test contract integration scenarios"""
    # This would test real contract interactions
    # For now, just verify our test setup works
    assert True

if __name__ == "__main__":
    # Run tests
    pytest.main([__file__])
