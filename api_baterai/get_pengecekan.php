
<?php
header("Content-Type: application/json; charset=UTF-8");
header("Access-Control-Allow-Origin: *");
header("Access-Control-Allow-Methods: GET, OPTIONS");
header("Access-Control-Allow-Headers: Content-Type");

if ($_SERVER['REQUEST_METHOD'] === 'OPTIONS') {
    http_response_code(204);
    exit;
}

if ($_SERVER['REQUEST_METHOD'] !== 'GET') {
    http_response_code(405);

    echo json_encode([
        "success" => false,
        "message" => "Gunakan metode GET"
    ]);

    exit;
}

mysqli_report(MYSQLI_REPORT_ERROR | MYSQLI_REPORT_STRICT);

try {

    require_once "koneksi.php";

    $sql = "SELECT
                p.id,
                p.baterai_id,
                b.kode_baterai,
                b.merek,
                b.model,
                b.kapasitas_wh,
                p.hasil,
                p.catatan,
                p.tanggal_pengecekan
            FROM pengecekan p
            INNER JOIN baterai b
                ON p.baterai_id = b.id
            ORDER BY p.tanggal_pengecekan DESC,
                     p.id DESC";

    $result = $conn->query($sql);

    $data = [];

    while ($row = $result->fetch_assoc()) {
        $data[] = $row;
    }

    echo json_encode([
        "success" => true,
        "total" => count($data),
        "data" => $data
    ], JSON_UNESCAPED_UNICODE);

} catch (Throwable $e) {

    error_log($e->getMessage());

    http_response_code(500);

    echo json_encode([
        "success" => false,
        "message" => "Gagal mengambil data pengecekan"
    ]);
}
