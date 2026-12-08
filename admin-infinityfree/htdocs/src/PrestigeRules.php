<?php

declare(strict_types=1);

final class PrestigeRules
{
    /** @param array<mixed,mixed> $catalog
     * @return list<string> */
    public static function errors(array $catalog): array
    {
        if (!array_key_exists('prestige', $catalog)) return [];
        $d = $catalog['prestige'];
        $keys = ['schemaVersion','firstStage','stageIncrease','coinBonus','tapBonus','specialChanceBonus','maxSpecialChanceBonus'];
        if (!is_array($d) || array_diff(array_keys($d), $keys) !== [] || array_diff($keys, array_keys($d)) !== [] || $d['schemaVersion'] !== 1) return ['Invalid prestige fields or schema.'];
        foreach (['firstStage' => 2, 'stageIncrease' => 0] as $key => $min) {
            if (!is_int($d[$key]) || $d[$key] < $min || $d[$key] > 1000000) return ['Invalid prestige stage requirement.'];
        }
        foreach (['coinBonus','tapBonus','specialChanceBonus','maxSpecialChanceBonus'] as $key) {
            if ((!is_int($d[$key]) && !is_float($d[$key])) || !is_finite((float) $d[$key]) || $d[$key] < 0 || $d[$key] > 1) return ['Invalid prestige bonus.'];
        }
        if ($d['specialChanceBonus'] > $d['maxSpecialChanceBonus']) return ['Prestige acquisition increment exceeds cap.'];
        return [];
    }
}
