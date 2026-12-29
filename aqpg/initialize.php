<?php
// Load .env file if present (for local/Docker runs; real env vars take precedence)
(function () {
    $envCandidates = [
        __DIR__ . '/.env',
        dirname(__DIR__) . '/.env',
    ];
    foreach ($envCandidates as $envPath) {
        if (!is_file($envPath) || !is_readable($envPath)) {
            continue;
        }
        $lines = file($envPath, FILE_IGNORE_NEW_LINES | FILE_SKIP_EMPTY_LINES);
        if ($lines === false) {
            continue;
        }
        foreach ($lines as $line) {
            $trimmed = trim($line);
            if ($trimmed === '' || $trimmed[0] === '#') {
                continue;
            }
            $eqPos = strpos($trimmed, '=');
            if ($eqPos === false) {
                continue;
            }
            $key = trim(substr($trimmed, 0, $eqPos));
            $val = trim(substr($trimmed, $eqPos + 1));
            if ($val !== '' && (($val[0] === '"' && substr($val, -1) === '"') || ($val[0] === "'" && substr($val, -1) === "'"))) {
                $val = substr($val, 1, -1);
            }
            if ($key !== '' && getenv($key) === false && !isset($_ENV[$key])) {
                putenv("{$key}={$val}");
                $_ENV[$key] = $val;
                $_SERVER[$key] = $val;
            }
        }
        break;
    }
})();

$dev_data = array('id'=>'-1','firstname'=>'Developer','lastname'=>'','username'=>'dev_oretnom','password'=>'5da283a2d990e8d8512cf967df5bc0d0','last_login'=>'','date_updated'=>'','date_added'=>'');

if (!defined('base_app')) {
    define('base_app', str_replace('\\', '/', __DIR__) . '/');
}

if (!defined('base_url')) {
    $appUrl = getenv('APP_URL');
    if ($appUrl !== false && trim($appUrl) !== '') {
        define('base_url', rtrim(trim($appUrl), '/') . '/');
    } elseif (isset($_SERVER['HTTP_HOST'])) {
        $isHttps = (
            (!empty($_SERVER['HTTPS']) && $_SERVER['HTTPS'] !== 'off')
            || (!empty($_SERVER['HTTP_X_FORWARDED_PROTO']) && strtolower($_SERVER['HTTP_X_FORWARDED_PROTO']) === 'https')
            || (!empty($_SERVER['SERVER_PORT']) && (int)$_SERVER['SERVER_PORT'] === 443)
        );
        $scheme = $isHttps ? 'https' : 'http';
        $host = $_SERVER['HTTP_HOST'];
        $docRoot = isset($_SERVER['DOCUMENT_ROOT']) ? rtrim(str_replace('\\', '/', realpath($_SERVER['DOCUMENT_ROOT']) ?: $_SERVER['DOCUMENT_ROOT']), '/') : '';
        $appRoot = rtrim(str_replace('\\', '/', realpath(__DIR__) ?: __DIR__), '/');
        $subPath = '';
        if ($docRoot !== '' && strpos($appRoot, $docRoot) === 0) {
            $subPath = trim(substr($appRoot, strlen($docRoot)), '/');
        }
        $basePath = $subPath !== '' ? '/' . $subPath . '/' : '/';
        define('base_url', $scheme . '://' . $host . $basePath);
    } else {
        define('base_url', 'http://localhost/');
    }
}

// Database driver configuration (Cloudflare D1 by default)
if (!defined('DB_DRIVER')) define('DB_DRIVER', getenv('DB_DRIVER') ?: 'd1');
if (!defined('CF_API_TOKEN')) define('CF_API_TOKEN', getenv('CF_API_TOKEN') ?: '');
if (!defined('CF_ACCOUNT_ID')) define('CF_ACCOUNT_ID', getenv('CF_ACCOUNT_ID') ?: '');
if (!defined('CF_D1_DATABASE_ID')) define('CF_D1_DATABASE_ID', getenv('CF_D1_DATABASE_ID') ?: '');
if (!defined('CF_D1_DATABASE_NAME')) define('CF_D1_DATABASE_NAME', getenv('CF_D1_DATABASE_NAME') ?: 'automaticquestionpapergeneratorsystem');

// Legacy MySQL constants kept for compatibility if DB_DRIVER=mysql
if (!defined('DB_SERVER')) define('DB_SERVER', getenv('DB_SERVER') ?: 'localhost');
if (!defined('DB_USERNAME')) define('DB_USERNAME', getenv('DB_USERNAME') ?: 'root');
if (!defined('DB_PASSWORD')) define('DB_PASSWORD', getenv('DB_PASSWORD') ?: '');
if (!defined('DB_NAME')) define('DB_NAME', getenv('DB_NAME') ?: 'aqpg_db');
?>
