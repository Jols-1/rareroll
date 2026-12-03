<?php

declare(strict_types=1);
require dirname(__DIR__) . '/src/bootstrap.php';
if (PHP_SAPI !== 'cli') exit(1);
try {
$expectedEmail = $argv[1] ?? '';
if (!filter_var($expectedEmail,FILTER_VALIDATE_EMAIL) || config()['supabase_url'] !== 'https://bimbaptpquotgbrlooze.supabase.co') throw new RuntimeException('Select the approved development account/profile.');
$folder=dirname(__DIR__) . '/storage/sessions/development';
if (!is_dir($folder)) throw new RuntimeException('Development session directory is missing.');
session_save_path($folder);session_name('rareroll_admin');
foreach (glob($folder . '/sess_*') ?: [] as $file) {
    $id=substr(basename($file),5);
    if (!preg_match('/^[a-zA-Z0-9,-]{16,128}$/D',$id)) continue;
    session_id($id);session_start(['use_cookies'=>false,'cache_limiter'=>'','use_strict_mode'=>true]);
    if (($_SESSION['user']??null) !== $expectedEmail) { session_abort(); continue; }
    $client=supabase();$identity=$client->identity();
    if (($argv[2]??'') === 'artwork-privacy') {
        $chunk=static fn(string $type,string $data):string=>pack('N',strlen($data)).$type.$data.pack('N',crc32($type.$data));
        $scan='';for($y=0;$y<17;$y++)$scan.="\0".str_repeat(pack('C4',155,85,170,255),17);
        $compressed=gzcompress($scan);if(!is_string($compressed))throw new RuntimeException('Cannot compress test image.');
        $png="\x89PNG\r\n\x1a\n".$chunk('IHDR',pack('NNCCCCC',17,17,8,6,0,0,0)).$chunk('IDAT',$compressed).$chunk('IEND','');
        $file=tempnam(sys_get_temp_dir(),'rr-private-');if(!is_string($file))throw new RuntimeException('Cannot create test image.');file_put_contents($file,$png);
        try {$image=ContentTransfer::image($file);ContentTransfer::stage($client,$file,$image);}finally{unlink($file);}
        $path='/storage/v1/object/rr-art/'.$image['id'].'/'.$image['sha256'];
        $owner=$client->send('GET',$path,null,$client->token());
        $anonymous=supabase();$hidden=$anonymous->rpc('rr_asset_v1',['p_id'=>$image['id']],false)===null;$denied=false;
        try {$anonymous->send('GET',$path);}catch(BackendError $error){if(!in_array($error->status,[401,403,422],true))throw $error;$denied=true;}
        if(!$hidden||!$denied||hash('sha256',$owner)!==$image['sha256'])throw new RuntimeException('Private Storage boundary failed.');
        session_write_close();echo json_encode(['ownerDigestVerified'=>true,'unpublishedMetadataHidden'=>true,'anonymousDirectStorageDenied'=>true,'developmentPrivateFixtureRetained'=>true],JSON_THROW_ON_ERROR)."\n";exit;
    }
    $auth=$_SESSION['auth']??null;
    if (!is_array($auth) || !is_string($auth['access']??null)) throw new RuntimeException('Invalid live session.');
    $previous=$auth['access'];$csrf=$_SESSION['csrf']??null;
    // Exercise the real refresh endpoint without waiting for JWT expiry or changing server TTL.
    $auth['expires']=time()-1; $_SESSION['auth']=$auth;
    $client->token();$after=$client->identity();
    $current=$_SESSION['auth']??null;
    if (!is_array($current)) throw new RuntimeException('Refreshed session missing.');
    $parts=explode('.',is_string($current['access']??null)?$current['access']:'');
    $claims=json_decode(base64_decode(strtr($parts[1]??'','-_','+/'))?:'{}',true);
    $lifetime=is_array($claims)&&is_int($claims['exp']??null)&&is_int($claims['iat']??null)?$claims['exp']-$claims['iat']:null;
    $result=['jwtLifetimeSeconds'=>$lifetime,'actualRefresh'=>true,'publisher'=>$after['canPublish'],'tokenRotated'=>($current['access']??null)!==$previous,'csrfPreserved'=>($_SESSION['csrf']??null)===$csrf,'sameAccount'=>$after['email']===$identity['email']];
    session_write_close();
    echo json_encode($result,JSON_THROW_ON_ERROR)."\n";exit;
}
throw new RuntimeException('Sign in and complete MFA in the visible development browser first.');

} catch (Throwable $error) { echo json_encode(['passed'=>false,'error'=>$error->getMessage()],JSON_THROW_ON_ERROR)."\n"; exit(1); }
