<?php

declare(strict_types=1);

final class WorldRules
{
    /** @param array<mixed,mixed> $catalog
     * @return list<string> */
    public static function errors(array $catalog, bool $localArt=false): array
    {
        if (!array_key_exists('worlds',$catalog)) return [];
        try { self::validate($catalog,$localArt); return []; }
        catch (DomainException $e) { return ['Worlds: '.$e->getMessage()]; }
    }
    /** @param array<mixed,mixed> $candidate
     * @param array<mixed,mixed>|null $previous
     * @return list<string> */
    public static function compatibility(array $candidate,?array $previous): array
    {
        if(!isset($previous['worlds']))return [];
        if(!isset($candidate['worlds']))return ['Published world IDs must remain.'];
        try {
            $old=self::map($previous['worlds']);$next=self::map($candidate['worlds']);
            $ids=array_column(self::rows($next['worlds']??null,64),'id');
            foreach(self::rows($old['worlds']??null,64) as $row)if(!in_array($row['id']??null,$ids,true))return ['Published world IDs must remain.'];
        }catch(DomainException $e){return [$e->getMessage()];}
        return [];
    }
    /** @param array<mixed,mixed> $catalog */
    private static function validate(array $catalog,bool $localArt): void
    {
        $d=self::map($catalog['worlds']);self::keys($d,['schemaVersion','worlds']);
        if (($d['schemaVersion']??null)!==1) throw new DomainException('Unsupported schema.');
        $worlds=self::rows($d['worlds']??null,64);$packs=self::rows($catalog['packs']??null,100);$ids=[];$prior=0;$points=[1,1000000];
        $stages=self::map($catalog['stages']??[]);$ranges=self::rows($stages['ranges']??[],64,true);$overrides=self::rows($stages['overrides']??[],256,true);$unlocks=self::map($stages['packUnlocks']??[]);
        if ($stages===[]) {
            foreach($packs as $p) { $id=self::text($p['id']??null);$unlocks[$id]=['beginner'=>1,'basic'=>3,'advanced'=>6,'premium'=>10,'legendary'=>15][$id]??1; }
            $initial=false;foreach($packs as $p)if(($p['spawnEnabled']??true)&&self::baseWeight($p)>0&&($unlocks[self::text($p['id']??null)]??1)===1)$initial=true;
            if(!$initial)foreach($packs as $p)if(($p['spawnEnabled']??true)&&self::baseWeight($p)>0){$unlocks[self::text($p['id']??null)]=1;break;}
        }
        foreach($ranges as $row)$points[]=$row['from'];
        foreach($overrides as $row){$points[]=$row['stage'];if(is_int($row['stage'])&&$row['stage']<1000000)$points[]=$row['stage']+1;}
        foreach($unlocks as $n)$points[]=$n;
        foreach($worlds as $v){
            self::keys($v,['id','name','description','startStage','eligiblePacks','spawnWeights','background','durability','coins']);
            $id=$v['id']??null;$name=$v['name']??null;$description=$v['description']??null;
            if(!is_string($id)||!preg_match('/^[a-z][a-z0-9_]{0,63}$/D',$id)||in_array($id,$ids,true)||!is_string($name)||trim($name)===''||mb_strlen($name)>80||!is_string($description)||mb_strlen($description)>1000)throw new DomainException('Invalid identity.');$ids[]=$id;
            $n=$v['startStage']??null;if(!is_int($n)||$n<1||$n>1000000||($prior===0&&$n!==1)||$n<=$prior)throw new DomainException('Stages must increase from 1.');$prior=$n;$points[]=$n;
            $pool=$v['eligiblePacks']??null;if(!is_array($pool)||!array_is_list($pool)||count($pool)<1||count($pool)>100)throw new DomainException('Invalid eligible pack pool.');
            $poolIds=[];foreach($pool as $pid){$pid=self::text($pid);if(!in_array($pid,array_column($packs,'id'),true))throw new DomainException('Unknown pack.');$poolIds[]=$pid;}
            if(count(array_unique($poolIds))!==count($poolIds))throw new DomainException('Duplicate packs.');$pool=$poolIds;
            foreach(self::map($v['spawnWeights']??null) as $key=>$weight){if(!in_array($key,$pool,true))throw new DomainException('Unknown pack weight.');self::number($weight,0,1000000);}
            self::number($v['durability']??null,.1,100);self::number($v['coins']??null,.1,100);
            if(!array_key_exists('background',$v))throw new DomainException('Missing background field.');
            $art=$v['background'];if($art!==null&&(!is_string($art)||!preg_match('~^(/assets/(sprout|moon|ember|grove|compass|crown|sun)\.svg|/art\.php\?id=[a-f0-9]{32}\.(png|jpg|webp))$~D',$art)))throw new DomainException('Invalid background.');
            if($localArt&&is_string($art)&&str_starts_with($art,'/art.php?id=')&&!is_file(dirname(__DIR__).'/storage/uploads/'.substr($art,12)))throw new DomainException('Background upload missing.');
        }
        foreach($points as $stage){
            if(!is_int($stage))throw new DomainException('Invalid stage boundary.');
            $world=$worlds[0];foreach($worlds as $v)if($v['startStage']<=$stage)$world=$v;
            $range=[];foreach($ranges as $v)if($v['from']<=$stage&&$v['to']>=$stage)$range=$v;
            $override=[];foreach($overrides as $v)if($v['stage']===$stage)$override=$v;
            $eligible=$override['eligiblePacks']??$range['eligiblePacks']??null;$weights=array_replace(self::map($range['spawnWeights']??[]),self::map($override['spawnWeights']??[]));$worldWeights=self::map($world['spawnWeights']);$found=false;
            foreach($packs as $p){$id=self::text($p['id']??null);$weight=$weights[$id]??self::baseWeight($p);
                if(($p['spawnEnabled']??true)===true&&($unlocks[$id]??1)<=$stage&&($eligible===null||(is_array($eligible)&&in_array($id,$eligible,true)))&&is_numeric($weight)&&$weight>0&&is_array($world['eligiblePacks'])&&in_array($id,$world['eligiblePacks'],true)&&($worldWeights[$id]??$weight)>0)$found=true;
            }
            if(!$found)throw new DomainException('No eligible free pack at Stage '.$stage.'.');
        }
    }
    /** @param array<string,mixed> $p */
    private static function baseWeight(array $p): float {return self::number($p['spawnWeight']??(['beginner'=>60,'basic'=>25,'advanced'=>10,'premium'=>4,'legendary'=>1][self::text($p['id']??null)]??1),0,1000000);}
    private static function text(mixed $v): string {if(!is_string($v))throw new DomainException('Expected text.');return $v;}
    /** @return array<string,mixed> */
    private static function map(mixed $v): array {if(!is_array($v)||($v!==[]&&array_is_list($v)))throw new DomainException('Expected object.');return $v;}
    /** @return list<array<string,mixed>> */
    private static function rows(mixed $v,int $max,bool $empty=false): array {if(!is_array($v)||!array_is_list($v)||count($v)>$max||(!$empty&&$v===[]))throw new DomainException('Invalid list.');return array_map(self::map(...),$v);}
    /** @param array<string,mixed> $v
     * @param list<string> $keys */
    private static function keys(array $v,array $keys): void {if(array_diff(array_keys($v),$keys)!==[])throw new DomainException('Unknown fields.');}
    private static function number(mixed $v,float $min,float $max): float {if((!is_int($v)&&!is_float($v))||!is_finite((float)$v)||$v<$min||$v>$max)throw new DomainException('Invalid numeric bounds.');return (float)$v;}
}
