import { ChainConfig } from './types';

export const CHAIN_IDS = {
  ABSTRACT: 11124,
  ETHEREUM: 1,
  ARBITRUM: 42161,
  POLYGON: 137,
  BASE: 8453,
} as const;

export const ROUTER_ADDRESSES: Record<number, string> = {
  [CHAIN_IDS.ABSTRACT]: '0x1234567890123456789012345678901234567890',
  [CHAIN_IDS.ETHEREUM]: '0x2345678901234567890123456789012345678901',
  [CHAIN_IDS.ARBITRUM]: '0x3456789012345678901234567890123456789012',
};

export const POOL_MANAGER_ADDRESSES: Record<number, string> = {
  [CHAIN_IDS.ABSTRACT]: '0x4567890123456789012345678901234567890123',
  [CHAIN_IDS.ETHEREUM]: '0x5678901234567890123456789012345678901234',
  [CHAIN_IDS.ARBITRUM]: '0x6789012345678901234567890123456789012345',
};

export const BRIDGE_ADAPTERS: Record<number, Record<string, string>> = {
  [CHAIN_IDS.ABSTRACT]: {
    layerzero: '0x7890123456789012345678901234567890123456',
    hyperlane: '0x8901234567890123456789012345678901234567',
  },
  [CHAIN_IDS.ETHEREUM]: {
    layerzero: '0x9012345678901234567890123456789012345678',
    hyperlane: '0x0123456789012345678901234567890123456789',
  },
};

export const COMMON_TOKENS: Record<number, any[]> = {
  [CHAIN_IDS.ABSTRACT]: [
    {
      address: '0xA0b86a33E6441b8435b662f0E2d0B5B0B5B0B5B0',
      symbol: 'WETH',
      name: 'Wrapped Ether',
      decimals: 18,
      chainId: CHAIN_IDS.ABSTRACT,
    },
    {
      address: '0xB1c87a44F7b8c9d8e9f0a1b2c3d4e5f6a7b8c9d0',
      symbol: 'USDC',
      name: 'USD Coin',
      decimals: 6,
      chainId: CHAIN_IDS.ABSTRACT,
    },
  ],
  [CHAIN_IDS.ETHEREUM]: [
    {
      address: '0xC02aaA39b223FE8D0A0e5C4F27eAD9083C756Cc2',
      symbol: 'WETH',
      name: 'Wrapped Ether',
      decimals: 18,
      chainId: CHAIN_IDS.ETHEREUM,
    },
    {
      address: '0xA0b86a33E6441b8435b662f0E2d0B5B0B5B0B5B0',
      symbol: 'USDC',
      name: 'USD Coin',
      decimals: 6,
      chainId: CHAIN_IDS.ETHEREUM,
    },
  ],
};

export const DEFAULT_SLIPPAGE = 0.005; // 0.5%
export const DEFAULT_DEADLINE = 1200; // 20 minutes

export const SUPPORTED_BRIDGES = ['layerzero', 'hyperlane', 'axelar'] as const;

export type SupportedBridge = typeof SUPPORTED_BRIDGES[number];