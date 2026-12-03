export default [{
    files: ['**/*.js', '**/*.mjs'],
    languageOptions: {
        ecmaVersion: 2023,
        sourceType: 'module',
        globals: Object.fromEntries(['window', 'document', 'location', 'history', 'fetch', 'FormData', 'Blob', 'URL', 'Intl', 'structuredClone', 'TextEncoder', 'confirm', 'clearTimeout', 'setTimeout'].map(name => [name, 'readonly'])),
    },
    rules: {
        'no-undef': 'error',
        'no-unused-vars': 'error',
        'no-var': 'error',
        'prefer-const': 'error',
        'eqeqeq': ['error', 'always'],
        'no-unreachable': 'error',
        'no-constant-condition': 'error',
        'no-duplicate-case': 'error',
    },
}];
