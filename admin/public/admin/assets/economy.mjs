/** Exact ordinary-card expectation, excluding upgrades, helpers and opening time. */
export function economyReport(catalog) {
    const defaults = {beginner: 60, basic: 25, advanced: 10, premium: 4, legendary: 1};
    const weight = pack => pack.spawnEnabled === false ? 0 : (pack.spawnWeight ?? defaults[pack.id] ?? 1);
    const total = catalog.packs.reduce((sum, pack) => sum + weight(pack), 0);
    const rows = catalog.packs.map(pack => {
        let perCard = 0;
        let valid = Math.abs(Object.values(pack.odds).reduce((a, b) => a + b, 0) - 100) < 0.00001;
        for (const [rarity, odds] of Object.entries(pack.odds)) {
            if (odds <= 0) continue;
            const cards = catalog.cards.filter(card => card.enabled && card.rarity === rarity && card.packs.includes(pack.id));
            if (!cards.length) { valid = false; continue; }
            perCard += odds / 100 * cards.reduce((sum, card) => sum + card.saleValue, 0) / cards.length;
        }
        const expectedCards = (pack.minCards + pack.maxCards) / 2;
        const sale = valid ? perCard * expectedCards : null;
        return {id: pack.id, name: pack.name, probability: total > 0 ? weight(pack) / total : 0, expectedCards, sale, progress: pack.tapsRequired};
    });
    const valid = total > 0 && rows.filter(row => row.probability > 0).every(row => row.sale !== null);
    const sale = valid ? rows.reduce((sum, row) => sum + row.probability * (row.sale ?? 0), 0) : null;
    const progress = rows.reduce((sum, row) => sum + row.probability * row.progress, 0);
    return {rows, sale, progress, perProgress: sale !== null && progress > 0 ? sale / progress : null};
}
