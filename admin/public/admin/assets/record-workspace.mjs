const mounted=new WeakMap();
const esc=v=>String(v??'').replace(/[&<>"']/g,c=>({'&':'&amp;','<':'&lt;','>':'&gt;','"':'&quot;',"'":'&#39;'}[c]));
export function preserveRecordWorkspace(root){const old=mounted.get(root);if(!old)return{keys:[],active:null,scroll:{},local:false};const state=old.capture();old.dispose();return state;}
export function disposeRecordWorkspaces(page){page.querySelectorAll('[data-record-workspace]').forEach(root=>mounted.get(root)?.dispose());}
/** Portal existing record nodes inside their original form; no cloned values or nested modals. */
export function mountRecordWorkspace(root,{state,records,actions=[],title='Records',sections}){
    const form=root.querySelector('form');if(!form)return;state.details??={};state.previews??={};state.focusByRecord??={};
    records=records.filter(record=>record.node);const byKey=new Map(records.map(record=>[record.key,record]));
    const added=records.filter(record=>!state.keys.includes(record.key));
    const hadKeys=state.keys.length>0;state.keys=records.map(record=>record.key);
    if(hadKeys&&added.length){state.active=added.at(-1).key;state.local=true;}
    if(!byKey.has(state.active))state.active=null;
    const original=[...form.childNodes],store=document.createElement('div');store.hidden=true;store.className='record-storage';
    original.forEach(node=>store.append(node));form.append(store);
    const submit=form.querySelector('[type=submit]'),alerts=[...form.querySelectorAll('[role=alert]')];
    const overview=document.createElement('section');overview.className='record-overview';
    overview.innerHTML=`<div class="action-row"><h2>${esc(title)}</h2><span data-local-status></span></div><div class="record-actions"></div><div class="record-summaries"></div><div class="record-alerts"></div><div class="editor-savebar"></div>`;
    const actionRoot=overview.querySelector('.record-actions');for(const selector of actions){const button=root.querySelector(selector);if(button)actionRoot.append(button);}
    const savebar=overview.querySelector('.editor-savebar');if(submit)savebar.append(submit);
    if(sections){
        overview.classList.add('categorized-workspace');
        overview.querySelector('.action-row > h2').remove();
        overview.querySelector('.record-summaries').remove();
        for(const section of sections){
            const node=document.createElement('section');node.className='workspace-category';
            node.innerHTML=`<div class="action-row"><h2>${esc(section.title)}</h2></div>`;
            if(section.description){const p=document.createElement('p');p.textContent=section.description;node.append(p);}
            if(section.inline){const content=store.querySelector(section.inline);if(content)node.append(content);}
            else{const list=document.createElement('div');list.className='record-summaries';list.dataset.recordGroup=section.prefix;node.append(list);}
            for(const selector of section.actions??[]){const button=store.querySelector(selector)??actionRoot.querySelector(selector);if(button)node.querySelector('.action-row').append(button);}
            overview.insertBefore(node,overview.querySelector('.record-alerts'));
        }
    }
    const discard=document.createElement('button');discard.type='button';discard.className='button';discard.textContent='Discard changes';discard.dataset.action='reload';savebar.append(discard);
    form.append(overview);
    const dialog=document.createElement('dialog');dialog.className='record-dialog';dialog.setAttribute('aria-label','Record editor');
    dialog.innerHTML='<header class="dialog-head"><div><button class="button small" type="button" data-record-back>Back</button><h2 data-record-title></h2></div><button type="button" class="icon-button" data-record-close aria-label="Close record editor">×</button></header><div class="record-dialog-body"></div><footer class="dialog-foot"><div data-record-errors></div><p data-operation-status role="status" aria-live="polite"></p><div class="dialog-actions"><button type="button" class="button" data-record-back>Back</button><button type="button" class="button primary" data-record-save>Save draft</button></div></footer>';
    form.append(dialog);const body=dialog.querySelector('.record-dialog-body'),errorRoot=overview.querySelector('.record-alerts');alerts.forEach(el=>{el.tabIndex=-1;errorRoot.append(el);});
    const anchors=new Map();for(const record of records){const anchor=document.createComment(record.key);record.node.before(anchor);anchors.set(record.key,anchor);record.node.dataset.focusRecord=record.key;}
    let active=null,opener=null,disposed=false;const position={x:window.scrollX,y:window.scrollY};
    function restore(){if(!active)return;const node=byKey.get(active)?.node,anchor=anchors.get(active);if(node&&anchor?.parentNode){anchor.after(node);node.classList.remove('record-active');}active=null;}
    function capture(){
        for(const el of form.querySelectorAll('[name^=preview],[name=tapRate]'))state.previews[el.name]=el.value;
        if(active)state.details[active]=[...body.querySelectorAll('details')].map((el,i)=>[i,el.open]);
        if(active){state.active=active;state.scroll[active]=body.scrollTop;const el=document.activeElement;if(el?.name&&body.contains(el)){const fields=[...byKey.get(active).node.querySelectorAll('[name]')];let selection=null;try{selection=[el.selectionStart,el.selectionEnd];}catch{}state.focusByRecord[active]={name:el.name,index:fields.indexOf(el),selection};}}
        return state;
    }
    function summaries(){
        overview.querySelector('[data-local-status]').textContent=state.local?'Unsaved local edits':'';
        for(const list of overview.querySelectorAll('.record-summaries'))list.innerHTML=records.filter(r=>!r.parent&&(!list.dataset.recordGroup||r.key.startsWith(list.dataset.recordGroup))).map(r=>`<button class="record-summary" type="button" data-open-record="${esc(r.key)}"><strong>${esc(r.title())}</strong><span>${esc(r.summary?.()??'')}</span><span aria-hidden="true">→</span></button>`).join('');
    }
    function open(key,remember=true){
        if(form.getAttribute('aria-busy')==='true')return;
        if(remember)capture();restore();const record=byKey.get(key);if(!record)return;
        state.active=key;active=key;body.replaceChildren(record.node);record.node.classList.add('record-active');
        const outer=record.node.matches('details')?record.node:record.node.querySelector(':scope>details');if(outer)outer.open=true;
        dialog.querySelector('[data-record-title]').textContent=(record.parent?byKey.get(record.parent).title()+' / ':'')+record.title();
        dialog.querySelector('header [data-record-back]').textContent=record.parent?'Back to shop':'All records';
        alerts.forEach(el=>dialog.querySelector('[data-record-errors]').append(el));
        if(!dialog.open){opener=document.activeElement;position.x=window.scrollX;position.y=window.scrollY;dialog.showModal();}
        for(const [i,value] of state.details[key]??[]){const el=body.querySelectorAll('details')[i];if(el)el.open=value;}
        body.scrollTop=state.scroll[key]??0;
        const focus=state.focusByRecord[key],fields=[...record.node.querySelectorAll('[name]')];
        const input=added.some(r=>r.key===key)&&hadKeys?(record.node.querySelector('[name$="-name"], [name=name]')??record.node.querySelector('input:not([disabled])')):focus?(fields.find(el=>el.name===focus.name)??fields[focus.index]):null;
        if(input){for(let parent=input.parentElement;parent&&parent!==body;parent=parent.parentElement)if(parent.tagName==='DETAILS')parent.open=true;input.focus({preventScroll:true});try{if(Array.isArray(focus?.selection)&&focus.selection[0]!==null)input.setSelectionRange(...focus.selection);}catch{}}
    }
    function back(){
        if(form.getAttribute('aria-busy')==='true')return;
        const parent=byKey.get(active)?.parent;capture();if(parent){open(parent,false);return;}
        restore();state.active=null;dialog.close();alerts.forEach(el=>errorRoot.append(el));summaries();window.scrollTo(position.x,position.y);if(opener?.isConnected)opener.focus({preventScroll:true});
    }
    for(const record of records.filter(r=>r.parent)){
        record.node.classList.add('record-child');const edit=document.createElement('button');edit.type='button';edit.className='button small record-child-edit';edit.textContent='Edit upgrade';edit.dataset.openRecord=record.key;record.node.append(edit);
    }
    const click=event=>{const button=event.target.closest('[data-open-record]');if(button){event.preventDefault();open(button.dataset.openRecord);}else{const summary=event.target.closest('summary'),child=summary?.closest('.record-child:not(.record-active)');if(child){event.preventDefault();open(child.dataset.focusRecord);}else capture();}};
    const input=event=>{if(!event.target.closest('[data-ui-only]')&&!event.target.name?.startsWith('preview')&&event.target.name!=='tapRate'){state.local=true;overview.querySelector('[data-local-status]').textContent='Unsaved local edits';}};
    const invalid=event=>{const record=event.target.closest('[data-focus-record]');if(record)open(record.dataset.focusRecord);};
    root.addEventListener('click',click);root.addEventListener('input',input);root.addEventListener('invalid',invalid,true);
    dialog.querySelectorAll('[data-record-back]').forEach(button=>button.onclick=back);dialog.querySelector('[data-record-close]').onclick=()=>{if(form.getAttribute('aria-busy')==='true')return;capture();restore();state.active=null;dialog.close();alerts.forEach(el=>errorRoot.append(el));summaries();window.scrollTo(position.x,position.y);};
    dialog.addEventListener('cancel',event=>{event.preventDefault();back();});dialog.querySelector('[data-record-save]').onclick=()=>form.requestSubmit(submit);
    for(const [name,value] of Object.entries(state.previews)){const el=[...form.querySelectorAll('[name]')].find(el=>el.name===name);if(el)el.value=value;}
    summaries();if(state.active)open(state.active,false);
    root.dataset.recordWorkspace='true';
    mounted.set(root,{capture,dispose(){disposed=true;capture();restore();if(dialog.open)dialog.close();dialog.remove();root.removeEventListener('click',click);root.removeEventListener('input',input);root.removeEventListener('invalid',invalid,true);root.removeEventListener('pointerdown',maintain,true);mounted.delete(root);}});
    // Child-only rebuilds (reward rows/overrides) keep the current editor and scroll owner.
    const maintain=()=>{capture();Promise.resolve().then(()=>{if(!disposed&&active){body.scrollTop=state.scroll[active]??body.scrollTop;}});};
    root.addEventListener('pointerdown',maintain,true);
}
