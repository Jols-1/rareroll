const art = {
    beginner:'pack-workshop.svg', basic:'pack-forest.svg', advanced:'pack-crystal.svg',
    premium:'pack-crystal.svg', legendary:'pack-workshop.svg',
};
const esc = value => String(value ?? '').replace(/[&<>"']/g,c=>({'&':'&amp;','<':'&lt;','>':'&gt;','"':'&quot;',"'":'&#39;'}[c]));
const bound=new WeakSet();
const formatter = new Intl.NumberFormat('en',{maximumFractionDigits:2});
export function formatMetric(value) {
    if (!Number.isFinite(value)) return '—';
    if (value !== 0 && Math.abs(value) < .01) return value < 0 ? '>-0.01' : '<0.01';
    return formatter.format(value);
}
export function packArtwork(id) { return '/admin/assets/' + (Object.hasOwn(art,id) ? art[id] : 'pack-placeholder.svg'); }
export function packPreview(pack = {}) {
    return `<figure class="pack-preview" title="Temporary admin preview; game artwork is unchanged."><img data-pack-art src="${packArtwork(pack.id)}" alt="${esc(pack.name || 'New pack')} preview" width="120" height="165"><figcaption>${Object.hasOwn(art,pack.id)?'Admin preview':'No artwork'}</figcaption></figure>`;
}
/** A missing/failed preview always resolves to the local neutral placeholder. */
export function bindPackFallback(root) {
    if(bound.has(root))return;bound.add(root);
    root.addEventListener('error',event=>{
        const img=event.target;
        if(img.matches?.('img[data-pack-art]') && !img.src.endsWith('/pack-placeholder.svg')) {
            img.src='/admin/assets/pack-placeholder.svg'; img.alt='Pack artwork not set';img.closest('figure').querySelector('figcaption').textContent='No artwork';
        }
    },true);
}
