<?php
if (!defined('DB_SERVER')) {
    require_once(__DIR__ . '/../initialize.php');
}
if (!defined('MYSQLI_ASSOC')) define('MYSQLI_ASSOC', 1);
if (!defined('MYSQLI_NUM')) define('MYSQLI_NUM', 2);
if (!defined('MYSQLI_BOTH')) define('MYSQLI_BOTH', 3);

/**
 * Translates common MySQL idioms used in legacy queries into SQLite/Cloudflare D1 compatible SQL.
 */
class D1SqlTranslator
{
    public static function translate(string $sql): string
    {
        $trimmed = trim($sql);
        if ($trimmed === '') {
            return $trimmed;
        }

        // Fix invalid "DELETE * FROM" syntax
        $trimmed = preg_replace('/^\s*DELETE\s+\*\s+FROM\b/i', 'DELETE FROM', $trimmed);

        // Convert MySQL "INSERT [INTO] tbl SET col=val, ..." to "INSERT INTO tbl (col, ...) VALUES (val, ...)"
        if (preg_match('/^\s*INSERT\s+(?:INTO\s+)?(`?[a-zA-Z0-9_]+`?)\s+SET\s+(.*)$/is', $trimmed, $m)) {
            $table = $m[1];
            $setClause = $m[2];
            $assignments = self::splitTopLevel($setClause, ',');
            $cols = [];
            $vals = [];
            foreach ($assignments as $assign) {
                $assign = trim($assign);
                if ($assign === '') {
                    continue;
                }
                $parts = self::splitFirstTopLevel($assign, '=');
                if ($parts !== null) {
                    $cols[] = trim($parts[0]);
                    $vals[] = trim($parts[1]);
                }
            }
            if (!empty($cols)) {
                $trimmed = 'INSERT INTO ' . $table . ' (' . implode(', ', $cols) . ') VALUES (' . implode(', ', $vals) . ')';
            }
        }

        // Replace outside-literal functions: RAND(), unix_timestamp(), CONCAT(...)
        $trimmed = self::replaceFunctionsOutsideLiterals($trimmed);

        return $trimmed;
    }

    private static function replaceFunctionsOutsideLiterals(string $sql): string
    {
        $len = strlen($sql);
        $out = '';
        $i = 0;
        $inQuote = null;

        while ($i < $len) {
            $ch = $sql[$i];

            if ($inQuote !== null) {
                $out .= $ch;
                if ($ch === $inQuote) {
                    if ($i + 1 < $len && $sql[$i + 1] === $inQuote) {
                        $out .= $sql[$i + 1];
                        $i += 2;
                        continue;
                    }
                    $inQuote = null;
                }
                $i++;
                continue;
            }

            if ($ch === "'" || $ch === '"' || $ch === '`') {
                $inQuote = $ch;
                $out .= $ch;
                $i++;
                continue;
            }

            // Check identifier boundary before matching function names
            $prevIsIdent = ($i > 0) && (ctype_alnum($sql[$i - 1]) || $sql[$i - 1] === '_');
            if (!$prevIsIdent) {
                // Match RAND()
                if (preg_match('/\GRAND\s*\(\s*\)/i', $sql, $m, 0, $i)) {
                    $out .= 'RANDOM()';
                    $i += strlen($m[0]);
                    continue;
                }
                // Match unix_timestamp(...) or unix_timestamp()
                if (preg_match('/\Gunix_timestamp\s*\(\s*(?:CURRENT_TIMESTAMP(?:\s*\(\s*\))?)?\s*\)/i', $sql, $m, 0, $i)) {
                    $out .= 'unixepoch()';
                    $i += strlen($m[0]);
                    continue;
                }
                // Match CONCAT(...)
                if (preg_match('/\GCONCAT\s*\(/i', $sql, $m, 0, $i)) {
                    $openPos = $i + strlen($m[0]) - 1;
                    $closePos = self::findMatchingParen($sql, $openPos);
                    if ($closePos !== null) {
                        $inner = substr($sql, $openPos + 1, $closePos - $openPos - 1);
                        $args = self::splitTopLevel($inner, ',');
                        $translatedArgs = array_map(function ($arg) {
                            return self::replaceFunctionsOutsideLiterals(trim($arg));
                        }, $args);
                        $out .= '(' . implode(' || ', $translatedArgs) . ')';
                        $i = $closePos + 1;
                        continue;
                    }
                }
            }

            $out .= $ch;
            $i++;
        }

        return $out;
    }

    private static function findMatchingParen(string $sql, int $openPos): ?int
    {
        $len = strlen($sql);
        $depth = 0;
        $inQuote = null;

        for ($i = $openPos; $i < $len; $i++) {
            $ch = $sql[$i];
            if ($inQuote !== null) {
                if ($ch === $inQuote) {
                    if ($i + 1 < $len && $sql[$i + 1] === $inQuote) {
                        $i++;
                        continue;
                    }
                    $inQuote = null;
                }
                continue;
            }
            if ($ch === "'" || $ch === '"' || $ch === '`') {
                $inQuote = $ch;
                continue;
            }
            if ($ch === '(') {
                $depth++;
            } elseif ($ch === ')') {
                $depth--;
                if ($depth === 0) {
                    return $i;
                }
            }
        }

        return null;
    }

    private static function splitTopLevel(string $str, string $delimiter): array
    {
        $len = strlen($str);
        $items = [];
        $buf = '';
        $depth = 0;
        $inQuote = null;

        for ($i = 0; $i < $len; $i++) {
            $ch = $str[$i];
            if ($inQuote !== null) {
                $buf .= $ch;
                if ($ch === $inQuote) {
                    if ($i + 1 < $len && $str[$i + 1] === $inQuote) {
                        $buf .= $str[$i + 1];
                        $i++;
                        continue;
                    }
                    $inQuote = null;
                }
                continue;
            }
            if ($ch === "'" || $ch === '"' || $ch === '`') {
                $inQuote = $ch;
                $buf .= $ch;
                continue;
            }
            if ($ch === '(') {
                $depth++;
            } elseif ($ch === ')') {
                $depth = max(0, $depth - 1);
            } elseif ($ch === $delimiter && $depth === 0) {
                $items[] = $buf;
                $buf = '';
                continue;
            }
            $buf .= $ch;
        }
        $items[] = $buf;

        return $items;
    }

    private static function splitFirstTopLevel(string $str, string $delimiter): ?array
    {
        $len = strlen($str);
        $depth = 0;
        $inQuote = null;

        for ($i = 0; $i < $len; $i++) {
            $ch = $str[$i];
            if ($inQuote !== null) {
                if ($ch === $inQuote) {
                    if ($i + 1 < $len && $str[$i + 1] === $inQuote) {
                        $i++;
                        continue;
                    }
                    $inQuote = null;
                }
                continue;
            }
            if ($ch === "'" || $ch === '"' || $ch === '`') {
                $inQuote = $ch;
                continue;
            }
            if ($ch === '(') {
                $depth++;
            } elseif ($ch === ')') {
                $depth = max(0, $depth - 1);
            } elseif ($ch === $delimiter && $depth === 0) {
                return [substr($str, 0, $i), substr($str, $i + 1)];
            }
        }

        return null;
    }
}

/**
 * mysqli_result-compatible wrapper over Cloudflare D1 query result rows.
 */
class D1Result
{
    public int $num_rows = 0;
    private array $rows = [];
    private int $cursor = 0;

    public function __construct(array $rows)
    {
        $this->rows = array_values($rows);
        $this->num_rows = count($this->rows);
    }

    public function fetch_assoc(): ?array
    {
        if ($this->cursor >= $this->num_rows) {
            return null;
        }
        return $this->rows[$this->cursor++];
    }

    public function fetch_row(): ?array
    {
        $row = $this->fetch_assoc();
        return $row === null ? null : array_values($row);
    }

    public function fetch_array(int $mode = MYSQLI_BOTH): ?array
    {
        $row = $this->fetch_assoc();
        if ($row === null) {
            return null;
        }
        if ($mode === MYSQLI_ASSOC) {
            return $row;
        }
        if ($mode === MYSQLI_NUM) {
            return array_values($row);
        }
        $both = [];
        $idx = 0;
        foreach ($row as $k => $v) {
            $both[$idx++] = $v;
            $both[$k] = $v;
        }
        return $both;
    }

    public function fetch_all(int $mode = MYSQLI_ASSOC): array
    {
        if ($mode === MYSQLI_NUM) {
            return array_map('array_values', $this->rows);
        }
        if ($mode === MYSQLI_BOTH) {
            $all = [];
            foreach ($this->rows as $row) {
                $both = [];
                $idx = 0;
                foreach ($row as $k => $v) {
                    $both[$idx++] = $v;
                    $both[$k] = $v;
                }
                $all[] = $both;
            }
            return $all;
        }
        return $this->rows;
    }

    public function data_seek(int $offset = 0): bool
    {
        if ($offset < 0 || $offset >= $this->num_rows) {
            return false;
        }
        $this->cursor = $offset;
        return true;
    }

    public function free(): void
    {
        $this->rows = [];
        $this->num_rows = 0;
        $this->cursor = 0;
    }
}

/**
 * mysqli_stmt-compatible wrapper over Cloudflare D1 parameterized queries.
 */
class D1Statement
{
    private D1Connection $conn;
    private string $sql;
    private array $params = [];
    private mixed $result = false;
    public string $error = '';

    public function __construct(D1Connection $conn, string $sql)
    {
        $this->conn = $conn;
        $this->sql = $sql;
    }

    public function bind_param(string $types, mixed &...$vars): bool
    {
        $this->params = [];
        foreach ($vars as $var) {
            $this->params[] = $var;
        }
        return true;
    }

    public function execute(): bool
    {
        $this->result = $this->conn->executeRaw($this->sql, $this->params);
        $this->error = $this->conn->error;
        return $this->result !== false;
    }

    public function get_result(): D1Result|false
    {
        if ($this->result instanceof D1Result) {
            return $this->result;
        }
        return false;
    }

    public function close(): bool
    {
        return true;
    }
}

/**
 * mysqli-compatible database client backed by Cloudflare D1 REST API.
 */
class D1Connection
{
    public string $error = '';
    public int $errno = 0;
    public int $insert_id = 0;
    public int $affected_rows = 0;

    private string $accountId;
    private string $databaseId;
    private string $apiToken;
    private static mixed $curlHandle = null;

    public function __construct(string $accountId, string $databaseId, string $apiToken)
    {
        $this->accountId = trim($accountId);
        $this->databaseId = trim($databaseId);
        $this->apiToken = trim($apiToken);

        if ($this->accountId === '' || $this->databaseId === '' || $this->apiToken === '') {
            $this->error = 'Cloudflare D1 credentials (CF_ACCOUNT_ID, CF_D1_DATABASE_ID, CF_API_TOKEN) are not configured.';
            $this->errno = 1;
        }
    }

    public function real_escape_string(string $string): string
    {
        return str_replace(["\0", "'"], ["", "''"], $string);
    }

    public function escape_string(string $string): string
    {
        return $this->real_escape_string($string);
    }

    public function prepare(string $sql): D1Statement|false
    {
        return new D1Statement($this, $sql);
    }

    public function query(string $sql): D1Result|bool
    {
        return $this->executeRaw($sql, []);
    }

    public function executeRaw(string $sql, array $params = []): D1Result|bool
    {
        $this->error = '';
        $this->errno = 0;
        $this->insert_id = 0;
        $this->affected_rows = 0;

        if ($this->accountId === '' || $this->databaseId === '' || $this->apiToken === '') {
            $this->error = 'Cloudflare D1 credentials are missing.';
            $this->errno = 1;
            return false;
        }

        $translatedSql = D1SqlTranslator::translate($sql);
        $endpoint = sprintf(
            'https://api.cloudflare.com/client/v4/accounts/%s/d1/database/%s/query',
            rawurlencode($this->accountId),
            rawurlencode($this->databaseId)
        );

        $payload = ['sql' => $translatedSql];
        if (!empty($params)) {
            $payload['params'] = array_values($params);
        }

        $body = json_encode($payload, JSON_UNESCAPED_UNICODE | JSON_UNESCAPED_SLASHES);
        if ($body === false) {
            $this->error = 'Failed to encode D1 query payload.';
            $this->errno = 1;
            return false;
        }

        if (self::$curlHandle === null) {
            self::$curlHandle = curl_init();
        }

        $ch = self::$curlHandle;
        curl_setopt_array($ch, [
            CURLOPT_URL => $endpoint,
            CURLOPT_POST => true,
            CURLOPT_POSTFIELDS => $body,
            CURLOPT_RETURNTRANSFER => true,
            CURLOPT_TIMEOUT => 20,
            CURLOPT_CONNECTTIMEOUT => 10,
            CURLOPT_HTTPHEADER => [
                'Authorization: Bearer ' . $this->apiToken,
                'Content-Type: application/json',
            ],
        ]);

        $response = curl_exec($ch);
        $curlErrNo = curl_errno($ch);
        $curlErr = curl_error($ch);
        $httpCode = (int)curl_getinfo($ch, CURLINFO_HTTP_CODE);

        if ($curlErrNo !== 0 || $response === false) {
            $this->error = 'Cloudflare D1 request failed: ' . $curlErr;
            $this->errno = $curlErrNo ?: 1;
            return false;
        }

        $decoded = json_decode($response, true);
        if (!is_array($decoded)) {
            $this->error = "Invalid JSON response from Cloudflare D1 (HTTP {$httpCode}).";
            $this->errno = $httpCode ?: 1;
            return false;
        }

        if (empty($decoded['success'])) {
            $msg = 'Cloudflare D1 query error';
            if (!empty($decoded['errors'][0]['message'])) {
                $msg = $decoded['errors'][0]['message'];
            }
            $this->error = $msg;
            $this->errno = (int)($decoded['errors'][0]['code'] ?? ($httpCode ?: 1));
            return false;
        }

        $firstResult = $decoded['result'][0] ?? [];
        $meta = $firstResult['meta'] ?? [];
        $this->insert_id = (int)($meta['last_row_id'] ?? 0);
        $this->affected_rows = (int)($meta['changes'] ?? 0);

        $isSelect = (bool)preg_match('/^\s*(SELECT|WITH|PRAGMA|EXPLAIN)\b/i', $translatedSql)
            || (bool)preg_match('/\bRETURNING\b/i', $translatedSql);

        if ($isSelect) {
            return new D1Result($firstResult['results'] ?? []);
        }

        return true;
    }

    public function close(): bool
    {
        return true;
    }
}

class DBConnection
{
    private $host = DB_SERVER;
    private $username = DB_USERNAME;
    private $password = DB_PASSWORD;
    private $database = DB_NAME;

    public $conn;

    public function __construct()
    {
        if (!isset($this->conn)) {
            if (defined('DB_DRIVER') && strtolower(DB_DRIVER) === 'mysql') {
                $this->conn = new mysqli($this->host, $this->username, $this->password, $this->database);
                if (!$this->conn || $this->conn->connect_error) {
                    echo 'Cannot connect to database server';
                    exit;
                }
            } else {
                $this->conn = new D1Connection(
                    defined('CF_ACCOUNT_ID') ? CF_ACCOUNT_ID : '',
                    defined('CF_D1_DATABASE_ID') ? CF_D1_DATABASE_ID : '',
                    defined('CF_API_TOKEN') ? CF_API_TOKEN : ''
                );
            }
        }
    }

    public function __destruct()
    {
        if ($this->conn) {
            $this->conn->close();
        }
    }
}
?>
