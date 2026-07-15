<?php
$SUPABASE_URL = 'https://jmcqlznwqwlwytqqdyxi.supabase.co';
$SUPABASE_KEY = 'sb_publishable_6FgxCSiAsq4ci8gGOtf4vQ_j7eG8-y_';

header('Access-Control-Allow-Origin: *');
header('Access-Control-Allow-Methods: GET,POST,PATCH,PUT,DELETE,OPTIONS');
header('Access-Control-Allow-Headers: authorization,apikey,content-type,prefer,x-client-info');

if ($_SERVER['REQUEST_METHOD'] === 'OPTIONS') {
  http_response_code(204);
  exit;
}

$path = isset($_GET['path']) ? $_GET['path'] : '';
$allowed = strpos($path, '/auth/v1/') === 0 ||
  strpos($path, '/rest/v1/') === 0 ||
  strpos($path, '/storage/v1/') === 0;

if (!$allowed) {
  http_response_code(400);
  header('Content-Type: application/json');
  echo json_encode(array('error' => 'Caminho Supabase nao permitido'));
  exit;
}

$headers = array(
  'apikey: ' . $SUPABASE_KEY,
  'Authorization: ' . (isset($_SERVER['HTTP_AUTHORIZATION']) ? $_SERVER['HTTP_AUTHORIZATION'] : 'Bearer ' . $SUPABASE_KEY),
  'Accept: ' . (isset($_SERVER['HTTP_ACCEPT']) ? $_SERVER['HTTP_ACCEPT'] : 'application/json'),
  'X-Client-Info: gestao-pro-php-proxy'
);

if (isset($_SERVER['CONTENT_TYPE'])) {
  $headers[] = 'Content-Type: ' . $_SERVER['CONTENT_TYPE'];
}
if (isset($_SERVER['HTTP_PREFER'])) {
  $headers[] = 'Prefer: ' . $_SERVER['HTTP_PREFER'];
}

$body = file_get_contents('php://input');
$ch = curl_init($SUPABASE_URL . $path);
curl_setopt($ch, CURLOPT_CUSTOMREQUEST, $_SERVER['REQUEST_METHOD']);
curl_setopt($ch, CURLOPT_HTTPHEADER, $headers);
curl_setopt($ch, CURLOPT_RETURNTRANSFER, true);
curl_setopt($ch, CURLOPT_HEADER, true);
curl_setopt($ch, CURLOPT_TIMEOUT, 20);

if (!in_array($_SERVER['REQUEST_METHOD'], array('GET', 'HEAD'))) {
  curl_setopt($ch, CURLOPT_POSTFIELDS, $body !== '' ? $body : '{}');
}

$response = curl_exec($ch);
if ($response === false) {
  http_response_code(502);
  header('Content-Type: application/json');
  echo json_encode(array('error' => 'Proxy PHP nao conseguiu conectar ao Supabase', 'detail' => curl_error($ch)));
  curl_close($ch);
  exit;
}

$headerSize = curl_getinfo($ch, CURLINFO_HEADER_SIZE);
$status = curl_getinfo($ch, CURLINFO_HTTP_CODE);
$responseHeaders = substr($response, 0, $headerSize);
$responseBody = substr($response, $headerSize);
curl_close($ch);

http_response_code($status);
if (stripos($responseHeaders, 'content-type:') !== false && preg_match('/content-type:\s*([^\r\n]+)/i', $responseHeaders, $matches)) {
  header('Content-Type: ' . trim($matches[1]));
} else {
  header('Content-Type: application/json');
}
echo $responseBody;
?>
