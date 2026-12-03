import {test} from 'node:test';
import assert from 'node:assert/strict';
import {economyReport} from '../public/admin/assets/economy.mjs';

const catalog = {
    packs: [
        {id: 'beginner', name: 'Beginner', minCards: 1, maxCards: 1, tapsRequired: 10, odds: {common: 50, rare: 50}},
        {id: 'basic', name: 'Basic', minCards: 1, maxCards: 3, tapsRequired: 20, odds: {common: 100}},
    ],
    cards: [
        {id: 'a', enabled: true, rarity: 'common', packs: ['beginner', 'basic'], saleValue: 10},
        {id: 'b', enabled: true, rarity: 'common', packs: ['beginner', 'basic'], saleValue: 30},
        {id: 'c', enabled: true, rarity: 'rare', packs: ['beginner'], saleValue: 100},
        {id: 'd', enabled: false, rarity: 'common', packs: ['beginner', 'basic'], saleValue: 10000},
    ],
};
test('exact ordinary draw expectation excludes disabled cards and weights free spawns', () => {
    const result = economyReport(catalog);
    assert.equal(result.rows[0].sale, 60);
    assert.equal(result.rows[1].sale, 40);
    assert.equal(result.rows[0].probability, 60 / 85);
    assert.ok(Math.abs(result.sale - (60 * 60 + 25 * 40) / 85) < 1e-10);
    assert.equal(result.perProgress, result.sale / result.progress);
});
test('disabled and zero-weight packs do not enter spawn expectation', () => {
    const copy = structuredClone(catalog); copy.packs[0].spawnEnabled = false;
    assert.equal(economyReport(copy).sale, 40);
    copy.packs[1].spawnWeight = 0;
    assert.equal(economyReport(copy).sale, null);
});
test('missing rarity pools fail visibly rather than returning an invented average', () => {
    const copy = structuredClone(catalog); copy.cards = copy.cards.filter(c => c.rarity !== 'rare');
    assert.equal(economyReport(copy).sale, null);
    assert.equal(economyReport(copy).rows[0].sale, null);
});
