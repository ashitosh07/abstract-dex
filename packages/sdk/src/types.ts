export interface Token {
  address: string;
  symbol: string;
  name: string;
  decimals: number;
  chainId: number;
  logoURI?: string;
}

export interface Pool {
  address: string;
  token0: Token;
  token1: Token;
  fee: number;
  liquidity: string;
  sqrtPriceX96: string;
}

export interface Quote {
  amountIn: string;
  amountOut: string;
  path: string[];
  pools: Pool[];
  priceImpact: number;
  gasEstimate: string;
  bridgeFee?: string;
}

export interface SwapParams {
  tokenIn: string;
  tokenOut: string;
  amountIn: string;
  minAmountOut: string;
  recipient: string;
  deadline: number;
}

export interface CrossChainSwapParams extends SwapParams {
  dstChainId: number;
  bridgeAdapter: string;
  bridgeFee: string;
}

export interface RouteStep {
  type: 'swap' | 'bridge';
  protocol: string;
  tokenIn: Token;
  tokenOut: Token;
  amountIn: string;
  amountOut: string;
  chainId: number;
  pool?: Pool;
  fee?: string;
}

export interface Route {
  steps: RouteStep[];
  totalAmountIn: string;
  totalAmountOut: string;
  priceImpact: number;
  gasEstimate: string;
  bridgeFees: string;
  executionTime: number;
}

export interface ChainConfig {
  chainId: number;
  name: string;
  rpcUrl: string;
  routerAddress: string;
  poolManagerAddress: string;
  bridgeAdapters: {
    layerzero?: string;
    hyperlane?: string;
    axelar?: string;
  };
  tokens: Token[];
}

export interface DexConfig {
  chains: ChainConfig[];
  defaultSlippage: number;
  defaultDeadline: number;
}