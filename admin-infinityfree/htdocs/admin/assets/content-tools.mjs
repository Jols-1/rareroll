/** Pure draft transformations. Call the existing revision-checked save once per operation. */
export function stableId(catalog, collection, id) {
    if (!/^[a-z][a-z0-9_]{0,63}$/.test(id) || catalog[collection].some(item => item.id === id)) {
        throw Error('Choose a new stable ID: lowercase letters, numbers and underscores.');
    }
    return id;
}

export function filterCards(catalog, {search = '', rarity = '', pack = '', status = '', sort = 'name', exactId = ''} = {}) {
    const cards = catalog.cards.filter(card => (!exactId || card.id === exactId) && `${card.name} ${card.id}`.toLowerCase().includes(search.toLowerCase()) &&
        (!rarity || card.rarity === rarity) && (!pack || card.packs.includes(pack)) &&
        (!status || card.enabled === (status === 'enabled')));
    return cards.sort((a, b) => sort === 'value' ? b.saleValue - a.saleValue || a.id.localeCompare(b.id) :
        sort === 'rarity' ? a.rarity.localeCompare(b.rarity) || a.name.localeCompare(b.name) : a.name.localeCompare(b.name) || a.id.localeCompare(b.id));
}

export function bulkCards(catalog, ids, {action, pack, value}) {
    const selected = new Set(ids);
    if (!selected.size || [...selected].some(id => !catalog.cards.some(card => card.id === id))) throw Error('Select existing cards first.');
    if (!['assign', 'remove', 'enable', 'disable', 'value'].includes(action)) throw Error('Choose a bulk action.');
    if (['assign', 'remove'].includes(action) && !catalog.packs.some(item => item.id === pack)) throw Error('Choose a pack.');
    if (action === 'value' && (!Number.isInteger(value) || value < 0 || value > 1000000000)) throw Error('Sale value must be a whole number between 0 and 1,000,000,000.');
    const draft = structuredClone(catalog);
    for (const card of draft.cards) {
        if (!selected.has(card.id)) continue;
        if (action === 'assign' && !card.packs.includes(pack)) card.packs.push(pack);
        if (action === 'remove') card.packs = card.packs.filter(id => id !== pack);
        if (action === 'enable' || action === 'disable') card.enabled = action === 'enable';
        if (action === 'value') card.saleValue = value;
    }
    return draft;
}

export function savePackPool(catalog, entry, ids, existingId = null) {
    if (existingId && entry.id !== existingId) throw Error('Existing pack IDs cannot change.');
    if (!existingId) stableId(catalog, 'packs', entry.id);
    const selected = new Set(ids);
    if ([...selected].some(id => !catalog.cards.some(card => card.id === id))) throw Error('The pool contains an unknown card.');
    const draft = structuredClone(catalog), index = draft.packs.findIndex(pack => pack.id === existingId);
    if (existingId && index < 0) throw Error('Pack no longer exists. Reload the draft.');
    if (existingId) draft.packs[index] = {...draft.packs[index], ...structuredClone(entry)};
    else draft.packs.push(structuredClone(entry));
    for (const card of draft.cards) {
        // Change only this pack's membership; enabled state and all other pools stay intact.
        if (selected.has(card.id) && !card.packs.includes(entry.id)) card.packs.push(entry.id);
        if (!selected.has(card.id)) card.packs = card.packs.filter(id => id !== entry.id);
    }
    return draft;
}

export function duplicateCard(catalog, sourceId, id) {
    stableId(catalog, 'cards', id);
    const source = catalog.cards.find(card => card.id === sourceId);
    if (!source) throw Error('Card no longer exists.');
    const draft = structuredClone(catalog);
    draft.cards.push({...structuredClone(source), id, name: `${source.name} copy`});
    return draft;
}

export function poolSummary(catalog, pack, ids) {
    const selected = new Set(ids), cards = catalog.cards.filter(card => selected.has(card.id));
    const rows = catalog.rarities.map(rarity => {
        const members = cards.filter(card => card.rarity === rarity.id && card.enabled);
        const odds = pack.odds[rarity.id] ?? 0;
        return {id: rarity.id, name: rarity.name, odds, enabled: members.length,
            mean: members.length ? members.reduce((sum, card) => sum + card.saleValue, 0) / members.length : 0};
    });
    const total = rows.reduce((sum, row) => sum + row.odds, 0);
    const valid = Math.abs(total - 100) < .00001 && rows.every(row => row.odds <= 0 || row.enabled > 0);
    return {rows, total, selected: cards.length, enabled: cards.filter(card => card.enabled).length,
        disabled: cards.filter(card => !card.enabled).length, valid,
        expectedCards: (pack.minCards + pack.maxCards) / 2,
        expectedCoins: valid ? rows.reduce((sum, row) => sum + row.odds / 100 * row.mean, 0) * (pack.minCards + pack.maxCards) / 2 : null};
}
