<?php

declare(strict_types=1);
require dirname(__DIR__) . '/src/bootstrap.php';
if (PHP_SAPI !== 'cli') exit(1);
try {
    if (config()['supabase_url']!=='https://bimbaptpquotgbrlooze.supabase.co') throw new RuntimeException('Approved development profile required.');
    $expected=$argv[1]??'';
    if (!filter_var($expected,FILTER_VALIDATE_EMAIL)) throw new RuntimeException('Provide the authorized development account email.');
    $folder=dirname(__DIR__).'/storage/sessions/development';
    session_save_path($folder);session_name('rareroll_admin');$cookie=null;$csrf=null;
    foreach(glob($folder.'/sess_*')?:[] as $file){
        $id=substr(basename($file),5);if(!preg_match('/^[a-zA-Z0-9,-]{16,128}$/D',$id))continue;
        session_id($id);session_start(['use_cookies'=>false,'cache_limiter'=>'','use_strict_mode'=>true]);
        if(($_SESSION['user']??null)===$expected){
            $identity=supabase()->identity();
            if(!$identity['canPublish'])throw new RuntimeException('Publisher membership required.');
            $cookie=session_id();$csrf=$_SESSION['csrf']??null;session_write_close();break;
        }
        session_abort();
    }
    if(!is_string($cookie)||!is_string($csrf))throw new RuntimeException('Complete live publisher login and MFA first.');
    /** @param array<string,mixed>|null $body @return array{status:int,data:mixed,raw:string} */
    $call=static function(string $path,?array $body=null,bool $authenticated=true,?string $image=null)use($cookie,$csrf):array{
        if(!str_starts_with($path,'/'))throw new RuntimeException('Local path required.');
        $curl=curl_init('http://127.0.0.1:8090'.$path);if($curl===false)throw new RuntimeException('HTTP unavailable.');
        $headers=[];
        if($authenticated){$headers[]='Cookie: rareroll_admin='.$cookie;$headers[]='X-CSRF-Token: '.$csrf;}
        curl_setopt_array($curl,[CURLOPT_RETURNTRANSFER=>true,CURLOPT_TIMEOUT=>30,CURLOPT_FOLLOWLOCATION=>false]);
        if($image!==null){curl_setopt($curl,CURLOPT_POST,true);curl_setopt($curl,CURLOPT_POSTFIELDS,['art'=>new CURLFile($image,'image/png','development-checker.png')]);}
        elseif($body!==null){$headers[]='Content-Type: application/json';curl_setopt($curl,CURLOPT_POSTFIELDS,json_encode($body,JSON_THROW_ON_ERROR));}
        curl_setopt($curl,CURLOPT_HTTPHEADER,$headers);$raw=curl_exec($curl);$status=(int)curl_getinfo($curl,CURLINFO_RESPONSE_CODE);curl_close($curl);
        if(!is_string($raw))throw new RuntimeException('Local HTTP request failed.');
        return ['status'=>$status,'data'=>json_decode($raw,true),'raw'=>$raw];
    };
    $expect=static function(bool $condition,string $message):void{if(!$condition)throw new RuntimeException($message);};
    $state=$call('/api.php?action=catalog');$s=$state['data'];
    $resume=($argv[2]??'')==='--resume-after-first-publication';
    $expect($state['status']===200&&is_array($s),'Development draft is unavailable.');
    $fixture=json_decode(file_get_contents(__DIR__.'/development_fixture.json')?:'',true,64,JSON_THROW_ON_ERROR);
    if(!is_array($fixture))throw new RuntimeException('Invalid fixture.');
    if($resume){
        $expect(($s['revision']??null)===1&&($s['currentVersion']??null)===1&&($s['catalog']['_devFixture']??null)==='phase65c-live-integration','Unexpected partial-test checkpoint; refusing to continue.');
        $v1=1;
    }else{
        $expect(($s['revision']??null)===0&&($s['currentVersion']??null)===null,'Expected empty development catalog; refusing to overwrite existing content.');
        $preview=$call('/api.php?action=preview',['catalog'=>$fixture]);
        $expect($preview['status']===200&&is_array($preview['data'])&&($preview['data']['issues']??null)===[],'Import preview failed.');
        $first=$call('/api.php?action=save',['revision'=>0,'catalog'=>$fixture]);$expect($first['status']===200,'First draft save failed.');
        $expect($call('/catalog.php',null,false)['status']===404,'Unpublished draft leaked.');
        $one=$call('/api.php?action=publish',['revision'=>1,'currentVersion'=>null]);$v1=is_array($one['data'])?($one['data']['currentVersion']??null):null;
        $expect($one['status']===200&&is_int($v1),'First publication failed.');
    }
    $public=$call('/catalog.php',null,false);$pub=is_array($public['data'])?$public['data']:[];
    $expect(($pub['version']??null)===$v1&&!isset($pub['catalog']['_devFixture']),'Public projection failed.');
    $expect($call('/api.php?action=save',['revision'=>0,'catalog'=>$fixture])['status']===409,'Stale revision accepted.');
    $invalid=$fixture;$invalid['packs'][0]['odds']['common']=0;
    $expect($call('/api.php?action=save',['revision'=>1,'catalog'=>$invalid])['status']===200,'Unfinished draft save failed.');
    $expect($call('/api.php?action=publish',['revision'=>2,'currentVersion'=>$v1])['status']===422,'Invalid publication accepted.');
    $expect(($call('/catalog.php',null,false)['data']['version']??null)===$v1,'Invalid publication changed the active release.');
    // Valid 16x16 PNG fixture, generated locally; no original artwork is modified.
    $chunk=static fn(string $type,string $data):string=>pack('N',strlen($data)).$type.$data.pack('N',crc32($type.$data));
    $raw='';for($y=0;$y<16;$y++){$raw.="\0";for($x=0;$x<16;$x++)$raw.=pack('C4',78,140,91,255);}
    $png="\x89PNG\r\n\x1a\n".$chunk('IHDR',pack('NNCCCCC',16,16,8,6,0,0,0)).$chunk('IDAT',gzcompress($raw)).$chunk('IEND','');
    $image=tempnam(sys_get_temp_dir(),'rr-dev-');if(!is_string($image))throw new RuntimeException('Cannot create fixture image.');file_put_contents($image,$png);
    try{$upload=$call('/upload.php',null,true,$image);}finally{unlink($image);}
    $art=is_array($upload['data'])?($upload['data']['art']??null):null;
    $expect($upload['status']===200&&is_string($art),'Real artwork staging failed.');
    if(!is_string($art))throw new RuntimeException('Artwork path missing.');
    $expect($call($art,null,false)['status']===404,'Staged artwork leaked anonymously.');
    $imagePreview=$call($art);$expect($imagePreview['status']===200&&hash('sha256',$imagePreview['raw'])===hash('sha256',$png),'Authenticated artwork digest mismatch.');
    $next=$fixture;$next['cards'][0]['art']=$art;$next['cards'][0]['description'].=' [Artwork test]';
    $expect($call('/api.php?action=save',['revision'=>2,'catalog'=>$next])['status']===200,'Artwork draft save failed.');
    $two=$call('/api.php?action=publish',['revision'=>3,'currentVersion'=>$v1]);$v2=is_array($two['data'])?($two['data']['currentVersion']??null):null;
    $expect($two['status']===200&&is_int($v2),'Artwork publication failed.');
    $publishedImage=$call($art,null,false);$expect($publishedImage['status']===200&&hash('sha256',$publishedImage['raw'])===hash('sha256',$png),'Published artwork digest mismatch.');
    $restore=$call('/api.php?action=rollback',['revision'=>3,'currentVersion'=>$v2,'version'=>$v1]);$v3=is_array($restore['data'])?($restore['data']['currentVersion']??null):null;
    $expect($restore['status']===200&&is_int($v3)&&$v3!==$v1,'Rollback did not append a release.');
    $history=$call('/api.php?action=history');$list=is_array($history['data'])?($history['data']['releases']??null):null;
    $expect(is_array($list)&&count($list)===3&&($list[0]['restored_from']??null)===$v1,'Immutable history mismatch.');
    $expect($call('/api.php?action=save',['revision'=>3,'catalog'=>$fixture])['status']===200,'Matching fixture draft restore failed.');
    $final=$call('/catalog.php',null,false);$payload=is_array($final['data'])?($final['data']['catalog']??null):null;
    $expectedPublic=$fixture;unset($expectedPublic['_devFixture']);
    $expect($final['status']===200&&$payload==$expectedPublic,'Anonymous rollback payload differs from original fixture.');
    $expect($call('/api.php?action=catalog',null,false)['status']===401,'Anonymous admin access allowed.');
    echo json_encode(['passed'=>true,'actualPublisherSession'=>true,'importPreview'=>true,'draftIsolation'=>true,'privateMetadataStripped'=>true,'staleConflict'=>true,'invalidPublishRejected'=>true,'stagedArtPrivate'=>true,'publishedArtDigestVerified'=>true,'anonymousAdminDenied'=>true,'releaseVersions'=>[$v1,$v2,$v3],'releaseCount'=>3,'draftRevision'=>4,'productionImported'=>false],JSON_THROW_ON_ERROR|JSON_PRETTY_PRINT)."\n";
}catch(Throwable $error){echo json_encode(['passed'=>false,'error'=>$error->getMessage()],JSON_THROW_ON_ERROR)."\n";exit(1);}
