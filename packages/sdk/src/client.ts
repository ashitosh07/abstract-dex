import { ethers } from 'ethers';
import { createPublicClient, createWalletClient, http, PublicClient, WalletClient } from 'viem';
import { DexConfig, ChainConfig, Token, Route } from './types';
import { Quoter } from './quoter';
import { Router } from './router';
import { CHAIN_IDS, DEFAULT_SLIPPAGE, DEFAULT_DEADLINE } from './constants';

export class AbstractDexClient {
  private quoter: Quoter;
  private router: Router;
  private config: DexConfig;
  private publicClients: Map<number, PublicClient> = new Map();
  private walletClients: Map<number, WalletClient> = new Map();

  constructor(config: DexConfig) {
    this.config = config;
    this.quoter = new Quoter(config);
    this.router = new Router(config);
    this.initializeClients();
  }

  private initializeClients() {
    this.config.chains.forEach(chain => {
      const publicClient = createPublicClient({
        transport: http(chain.rpcUrl),
      });
      this.publicClients.set(chain.chainId, publicClient);
    });
  }

  public setWalletClient(chainId: number, walletClient: WalletClient) {
    this.walletClients.set(chainId, walletClient);
  }

  public getPublicClient(chainId: number): PublicClient | undefined {
    return this.publicClients.get(chainId);
  }

  public getWalletClient(chainId: number): WalletClient | undefined {
    return this.walletClients.get(chainId);
  }

  public async getQuote(
    tokenIn: Token,
    tokenOut: Token,
    amountIn: string,
    slippage: number = DEFAULT_SLIPPAGE
  ): Promise<Route[]> {
    return this.quoter.getRoutes(tokenIn, tokenOut, amountIn, slippage);
  }

  public async executeSameChainSwap(
    tokenIn: Token,
    tokenOut: Token,
    amountIn: string,
    minAmountOut: string,
    recipient: string,
    deadline: number = DEFAULT_DEADLINE
  ): Promise<string> {
    return this.router.executeSameChainSwap(
      tokenIn,
      tokenOut,
      amountIn,
      minAmountOut,
      recipient,
      deadline
    );
  }

  public async executeCrossChainSwap(
    route: Route,
    recipient: string,
    deadline: number = DEFAULT_DEADLINE
  ): Promise<string> {
    return this.router.executeCrossChainSwap(route, recipient, deadline);
  }

  public async estimateGas(
    tokenIn: Token,
    tokenOut: Token,
    amountIn: string,
    recipient: string
  ): Promise<bigint> {
    const publicClient = this.getPublicClient(tokenIn.chainId);
    if (!publicClient) {
      throw new Error(`No public client for chain ${tokenIn.chainId}`);
    }

    // Estimate gas for the swap transaction
    // This is a simplified implementation
    return BigInt(200000);
  }

  public getSupportedTokens(chainId: number): Token[] {
    const chain = this.config.chains.find(c => c.chainId === chainId);
    return chain?.tokens || [];
  }

  public getSupportedChains(): ChainConfig[] {
    return this.config.chains;
  }

  public async getTokenBalance(token: Token, address: string): Promise<string> {
    const publicClient = this.getPublicClient(token.chainId);
    if (!publicClient) {
      throw new Error(`No public client for chain ${token.chainId}`);
    }

    try {
      const balance = await publicClient.readContract({
        address: token.address as `0x${string}`,
        abi: [
          {
            name: 'balanceOf',
            type: 'function',
            stateMutability: 'view',
            inputs: [{ name: 'account', type: 'address' }],
            outputs: [{ name: '', type: 'uint256' }],
          },
        ],
        functionName: 'balanceOf',
        args: [address as `0x${string}`],
      });

      return balance.toString();
    } catch (error) {
      console.error('Error fetching token balance:', error);
      return '0';
    }
  }

  public async approveToken(
    token: Token,
    spender: string,
    amount: string
  ): Promise<string> {
    const walletClient = this.getWalletClient(token.chainId);
    if (!walletClient) {
      throw new Error(`No wallet client for chain ${token.chainId}`);
    }

    const hash = await walletClient.writeContract({
      address: token.address as `0x${string}`,
      abi: [
        {
          name: 'approve',
          type: 'function',
          stateMutability: 'nonpayable',
          inputs: [
            { name: 'spender', type: 'address' },
            { name: 'amount', type: 'uint256' },
          ],
          outputs: [{ name: '', type: 'bool' }],
        },
      ],
      functionName: 'approve',
      args: [spender as `0x${string}`, BigInt(amount)],
    });

    return hash;
  }

  public async getAllowance(
    token: Token,
    owner: string,
    spender: string
  ): Promise<string> {
    const publicClient = this.getPublicClient(token.chainId);
    if (!publicClient) {
      throw new Error(`No public client for chain ${token.chainId}`);
    }

    try {
      const allowance = await publicClient.readContract({
        address: token.address as `0x${string}`,
        abi: [
          {
            name: 'allowance',
            type: 'function',
            stateMutability: 'view',
            inputs: [
              { name: 'owner', type: 'address' },
              { name: 'spender', type: 'address' },
            ],
            outputs: [{ name: '', type: 'uint256' }],
          },
        ],
        functionName: 'allowance',
        args: [owner as `0x${string}`, spender as `0x${string}`],
      });

      return allowance.toString();
    } catch (error) {
      console.error('Error fetching allowance:', error);
      return '0';
    }
  }
}