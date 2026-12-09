import test from 'node:test';
import assert from 'node:assert/strict';
import {formatMetric,packArtwork,packPreview} from '../public/admin/assets/pack-visuals.mjs';

test('summary formatting is practical without displaying small positive probabilities as zero',()=>{
    assert.equal(formatMetric(33.333333333),'33.33');
    assert.equal(formatMetric(.00001),'<0.01');
    assert.equal(formatMetric(0),'0');
    assert.equal(formatMetric(1000000),'1,000,000');
    assert.equal(formatMetric(NaN),'—');
});
test('pack previews remain admin-only, escaped and deterministic with a neutral fallback',()=>{
    assert.equal(packArtwork('beginner'),'/admin/assets/pack-workshop.svg');
    assert.equal(packArtwork('custom_pack'),'/admin/assets/pack-placeholder.svg');
    assert.equal(packArtwork('constructor'),'/admin/assets/pack-placeholder.svg');
    assert.match(packPreview({id:'custom_pack',name:'<New pack>'}),/No artwork/);
    assert.match(packPreview({name:'<New pack>'}),/&lt;New pack&gt;/);
    assert.doesNotMatch(packPreview({id:'https://other.test/p.png'}),/https:/);
});
