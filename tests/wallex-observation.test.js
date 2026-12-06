'use strict';
const test = require('node:test');
const assert = require('node:assert/strict');

let modulePromise;
const load = () => modulePromise ??= import('../supabase/functions/refresh-toman-market-prices/wallex-observation.mjs');

test('Wallex dash lastPrice remains no-trade while bid and ask stay separate quotes', async () => {
  const { readWallexObservation } = await load();
  const observation = readWallexObservation({
    lastPrice: '-',
    bidPrice: '3994',
    askPrice: '8999',
    '24h_quoteVolume': '0',
  });
  assert.equal(observation.lastTradePrice, null);
  assert.equal(observation.tradeStatus, 'no_recent_trade');
  assert.equal(observation.bid, 3994);
  assert.equal(observation.ask, 8999);
  assert.notEqual(observation.lastTradePrice, observation.bid);
  assert.notEqual(observation.lastTradePrice, observation.ask);
});

test('Wallex valid last trade is retained without using the order book as fallback', async () => {
  const { readWallexObservation } = await load();
  const observation = readWallexObservation({
    lastPrice: '12500',
    bidPrice: '12400',
    askPrice: '12600',
  });
  assert.equal(observation.lastTradePrice, 12500);
  assert.equal(observation.tradeStatus, 'last_trade_available');
  assert.equal(observation.bid, 12400);
  assert.equal(observation.ask, 12600);
});

test('missing last trade does not become a synthetic price even when both quotes exist', async () => {
  const { readWallexObservation } = await load();
  const observation = readWallexObservation({ bidPrice: 10, askPrice: 12 });
  assert.equal(observation.lastTradePrice, null);
  assert.equal(observation.tradeStatus, 'no_recent_trade');
});
