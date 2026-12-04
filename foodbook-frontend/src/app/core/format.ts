import { Category } from './models';

export const CATEGORY_EMOJI: Record<Category, string> = {
  RESTAURANT: '🍽️',
  CAFE: '☕',
  BAKERY: '🥐',
  PASTRY: '🍰',
  STREET_FOOD: '🌯',
  FAST_FOOD: '🍔',
  SEAFOOD_STALL: '🐟',
  ICE_CREAM: '🍦',
  MARKET: '🛒',
};

export const CATEGORY_COLOR: Record<Category, string> = {
  RESTAURANT: '#e0533d',
  CAFE: '#8d6e63',
  BAKERY: '#f9a825',
  PASTRY: '#ec407a',
  STREET_FOOD: '#ef6c00',
  FAST_FOOD: '#d84315',
  SEAFOOD_STALL: '#0277bd',
  ICE_CREAM: '#26a69a',
  MARKET: '#558b2f',
};

export function price(level: number | null): string {
  return level ? '$'.repeat(level) : '';
}

/** Casablanca city centre, where the demo data lives. */
export const CASABLANCA: [number, number] = [33.585, -7.62];
