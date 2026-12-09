let pending=false,last=null;
const labels={save:'Saving draft',publish:'Publishing',rollback:'Restoring release',import:'Importing draft',preview:'Checking import'};
export const operationPending=()=>pending;
export function clearOperationStatus(){if(!pending){last=null;refreshOperationStatus();}}
function status(){
    let node=document.querySelector('#operation-feedback');
    if(!node){node=document.createElement('div');node.id='operation-feedback';node.setAttribute('role','status');node.setAttribute('aria-live','polite');document.body.append(node);}
    return node;
}
export function refreshOperationStatus(){
    const node=status();node.hidden=!last;if(!last){document.querySelectorAll('[data-operation-status]').forEach(el=>el.textContent='');return;}
    node.replaceChildren();node.dataset.state=last.state;
    const text=document.createElement('span');text.textContent=last.text;node.append(text);
    document.querySelectorAll('[data-operation-status]').forEach(el=>{el.textContent=last.text;el.dataset.state=last.state;if(last.retry){const retry=document.createElement('button');retry.type='button';retry.className='button small';retry.textContent='Retry';retry.onclick=last.retry;el.append(' ',retry);}});
    if(last.retry){const retry=document.createElement('button');retry.type='button';retry.className='button small';retry.textContent='Retry';retry.onclick=last.retry;node.append(retry);}
    if(!pending){const dismiss=document.createElement('button');dismiss.type='button';dismiss.textContent='Dismiss';dismiss.onclick=()=>{last=null;refreshOperationStatus();};node.append(dismiss);}
}
/** Wrap a confirmed server operation, never a catalog mutation or an automatic retry. */
export async function withFeedback(label,job){
    if(pending)throw Error('Wait for the current operation to finish.');
    const trigger=document.activeElement,form=trigger?.closest('form'),scope=form??trigger?.closest('dialog')??trigger?.closest('section');
    const controls=[...(scope?.querySelectorAll('input,select,textarea,button')??[])].map(el=>[el,el.disabled]);
    const original=trigger?.tagName==='BUTTON'?trigger.innerHTML:null;
    pending=true;last={state:'busy',text:label+'…'};if(scope)scope.setAttribute('aria-busy','true');
    for(const [el]of controls)el.disabled=true;
    if(original!==null){trigger.innerHTML='<span class="operation-spinner" aria-hidden="true"></span> '+label+'…';trigger.disabled=true;}
    refreshOperationStatus();
    try{const result=await job();last={state:'success',text:({'Saving draft':'Draft saved.',Publishing:'Catalog published.','Restoring release':'Release restored.','Uploading artwork':'Artwork uploaded.','Checking import':'Import checked.','Updating release':'Release updated.'})[label]??'Request confirmed.'};return result;}
    catch(error){last={state:'error',text:error.message};if(error.status!==409&&trigger?.isConnected&&trigger.tagName==='BUTTON')last.retry=()=>{if(pending)return;if(trigger.form&&trigger.type==='submit')trigger.form.requestSubmit(trigger);else trigger.click();};if(error.status!==409&&trigger?.isConnected&&trigger.type==='file')last.retry=()=>{if(!pending)trigger.dispatchEvent(new window.Event('change',{bubbles:true}));};throw error;}
    finally{pending=false;if(scope)scope.removeAttribute('aria-busy');for(const [el,disabled]of controls)el.disabled=disabled;if(original!==null&&trigger.isConnected){trigger.innerHTML=original;trigger.disabled=false;}refreshOperationStatus();}
}
export function operationLabel(action){return labels[action]??'Updating draft';}
