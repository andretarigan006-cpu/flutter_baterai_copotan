
<?php
header("Content-Type: application/json; charset=UTF-8");
header("Access-Control-Allow-Origin: *");
header("Access-Control-Allow-Methods: POST, OPTIONS");
header("Access-Control-Allow-Headers: Content-Type");

if ($_SERVER['REQUEST_METHOD'] === 'OPTIONS') {
    http_response_code(204);
    exit;
}

function respon($success, $message, $code = 200) {
    http_response_code($code);

    echo json_encode([
        "success" => $success,
        "message" => $message
    ]);

    exit;
}

if ($_SERVER['REQUEST_METHOD'] !== 'POST') {
    respon(false, "Gunakan metode POST", 405);
}

mysqli_report(MYSQLI_REPORT_ERROR | MYSQLI_REPORT_STRICT);

require_once "koneksi.php";

$data = json_decode(
    file_get_contents("php://input"),
    true
);

if (!is_array($data)) {
    respon(false, "Format JSON tidak valid", 400);
}

// Mengambil data dari Flutter

$id = filter_var(
    $data['id'] ?? null,
    FILTER_VALIDATE_INT
);

$kode = trim($data['kode_baterai'] ?? '');
$merek = trim($data['merek'] ?? '');
$model = trim($data['model'] ?? '');
$kapasitas = $data['kapasitas_wh'] ?? null;
$kondisi = trim($data['kondisi_fisik'] ?? '');
$status = $data['status'] ?? 'Perlu Diperiksa';

// Validasi data

if (
    !$id ||
    $id <= 0 ||
    $kode === '' ||
    $merek === '' ||
    $model === '' ||
    !is_numeric($kapasitas)
) {
    respon(false, "Data belum lengkap", 400);
}

if ($kapasitas <= 0 || $kapasitas > 99999999.99) {
    respon(false, "Kapasitas tidak valid", 400);
}

if (
    mb_strlen($kode) > 20 ||
    mb_strlen($merek) > 100 ||
    mb_strlen($model) > 100 ||
    mb_strlen($kondisi) > 100
) {
    respon(false, "Panjang data melebihi batas", 400);
}

$status_valid = [
    'Layak',
    'Perlu Diperiksa',
    'Tidak Layak'
];

if (!in_array($status, $status_valid, true)) {
    respon(false, "Status tidak valid", 400);
}

$kapasitas = (float) $kapasitas;

if ($kondisi === '') {
    $kondisi = null;
}

try {

    $conn->begin_transaction();

    // Memeriksa apakah baterai tersedia

    $cek = $conn->prepare(
        "SELECT id, status FROM baterai
         WHERE id = ? FOR UPDATE"
    );

    $cek->bind_param("i", $id);
    $cek->execute();

    $hasil = $cek->get_result();

    if ($hasil->num_rows === 0) {
        $conn->rollback();
        respon(false, "Data baterai tidak ditemukan", 404);
    }

    $data_lama = $hasil->fetch_assoc();

    // Memperbarui data baterai

    $sql = "UPDATE baterai SET
                kode_baterai = ?,
                merek = ?,
                model = ?,
                kapasitas_wh = ?,
                kondisi_fisik = ?,
                status = ?
            WHERE id = ?";

    $stmt = $conn->prepare($sql);

    $stmt->bind_param(
        "sssdssi",
        $kode,
        $merek,
        $model,
        $kapasitas,
        $kondisi,
        $status,
        $id
    );

    $stmt->execute();

    // Menyimpan aktivitas ke tabel riwayat

    $aktivitas = "Edit Baterai";

    $keterangan = "Memperbarui baterai " .
                  $kode .
                  ". Status sebelumnya: " .
                  $data_lama['status'] .
                  ". Status terbaru: " .
                  $status;

    $sql_riwayat = "INSERT INTO riwayat
                    (baterai_id, aktivitas, keterangan)
                    VALUES (?, ?, ?)";

    $riwayat = $conn->prepare($sql_riwayat);

    $riwayat->bind_param(
        "iss",
        $id,
        $aktivitas,
        $keterangan
    );

    $riwayat->execute();

    $conn->commit();

    respon(true, "Data baterai berhasil diperbarui");

} catch (Throwable $e) {

    $conn->rollback();

    if ($e->getCode() == 1062) {
        respon(false, "Kode baterai sudah digunakan", 409);
    }

    error_log($e->getMessage());

    respon(false, "Gagal memperbarui data baterai", 500);
}
?>
