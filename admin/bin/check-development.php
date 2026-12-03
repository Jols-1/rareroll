<?php

declare(strict_types=1);
require dirname(__DIR__) . '/src/bootstrap.php';
if (PHP_SAPI !== 'cli') exit(1);
$c = config();
if ($c['backend'] !== 'supabase' || $c['supabase_url'] !== 'https://bimbaptpquotgbrlooze.supabase.co') throw new RuntimeException('Use the confirmed development profile.');
// Constructor also rejects privileged keys and insecure project origins.
new Supabase($c);
/** @return array{status:int,body:mixed} */
function inspectDevelopment(string $method, string $path, ?string $profile = null): array
{
    $c = config();
    $curl = curl_init($c['supabase_url'] . $path);
    if ($curl === false) throw new RuntimeException('Transport unavailable.');
    $headers = ['apikey: ' . $c['supabase_key'], 'Authorization: Bearer ' . $c['supabase_key'], 'Content-Type: application/json'];
    if ($profile !== null) $headers[] = 'Accept-Profile: ' . $profile;
    curl_setopt_array($curl,[CURLOPT_RETURNTRANSFER=>true,CURLOPT_CUSTOMREQUEST=>$method,CURLOPT_HTTPHEADER=>$headers,CURLOPT_TIMEOUT=>15,CURLOPT_FOLLOWLOCATION=>false,CURLOPT_SSL_VERIFYPEER=>true,CURLOPT_SSL_VERIFYHOST=>2]);
    if ($method === 'POST') curl_setopt($curl,CURLOPT_POSTFIELDS,'{}');
    $raw = curl_exec($curl); $status = (int) curl_getinfo($curl,CURLINFO_RESPONSE_CODE); curl_close($curl);
    if (!is_string($raw) || $status === 0) throw new RuntimeException('Development HTTPS request failed. TLS verification remains enabled.');
    return ['status'=>$status,'body'=>json_decode($raw,true,64,JSON_THROW_ON_ERROR)];
}
$settings=inspectDevelopment('GET','/auth/v1/settings');
$s=is_array($settings['body'])?$settings['body']:[];
$catalog=inspectDevelopment('POST','/rest/v1/rpc/rr_catalog_v1');
$admin=inspectDevelopment('POST','/rest/v1/rpc/rr_admin_draft');
$private=inspectDevelopment('GET','/rest/v1/catalog_draft','rareroll_private');
$api=inspectDevelopment('GET','/rest/v1/');
$authSchema=inspectDevelopment('GET','/rest/v1/users','auth');
$storageSchema=inspectDevelopment('GET','/rest/v1/objects','storage');
$body=is_array($api['body'])?$api['body']:[];
$privateBody=is_array($private['body'])?$private['body']:[];
$external=is_array($s['external']??null)?$s['external']:[];
$report=[
    'project'=>'bimbaptpquotgbrlooze',
    'tlsVerified'=>true,
    'settingsStatus'=>$settings['status'],
    'publicSignupDisabled'=>$s['disable_signup']??null,
    'emailConfirmationRequired'=>($s['mailer_autoconfirm']??null)===false,
    'anonymousSignInDisabled'=>($external['anonymous_users']??null)===false,
    'catalog'=>['status'=>$catalog['status'],'releasePresent'=>is_array($catalog['body']),'version'=>is_array($catalog['body'])?($catalog['body']['version']??null):null],
    'anonymousAdmin'=>['status'=>$admin['status'],'denied'=>in_array($admin['status'],[401,403],true)],
    'privateSchema'=>['status'=>$private['status'],'excluded'=>$private['status']===406&&($privateBody['code']??null)==='PGRST106','allowedSchemaMessage'=>$privateBody['message']??null],
    'authSchemaExcluded'=>$authSchema['status']===406,
    'storageSchemaExcluded'=>$storageSchema['status']===406,
    'openApiStatus'=>$api['status'],
    'publicPaths'=>is_array($body['paths']??null)?array_keys($body['paths']):[],
];
echo json_encode($report,JSON_THROW_ON_ERROR|JSON_PRETTY_PRINT|JSON_UNESCAPED_SLASHES)."\n";
