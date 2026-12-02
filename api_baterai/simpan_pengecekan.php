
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

// Mengambil data pengecekan

$baterai_id = filter_var(
    $data['baterai_id'] ?? null,
    FILTER_VALIDATE_INT
);

$hasil = $data['hasil'] ?? '';
$catatan = $data['catatan'] ?? '';

if (!is_string($hasil) || !is_string($catatan)) {
    respon(false, "Format data tidak valid", 400);
}

$hasil = trim($hasil);
$catatan = trim($catatan);

// Validasi data

if (!$baterai_id || $baterai_id <= 0) {
    respon(false, "ID baterai tidak valid", 400);
}

$status_valid = [
    'Layak',
    'Perlu Diperiksa',
    'Tidak Layak'
];

if (!in_array($hasil, $status_valid, true)) {
    respon(false, "Hasil pengecekan tidak valid", 400);
}

if (strlen($catatan) > 65535) {
    respon(false, "Catatan terlalu panjang", 400);
}

try {

    $conn->begin_transaction();

    // Memeriksa data baterai

    $cek = $conn->prepare(
        "SELECT id, kode_baterai, merek, status
         FROM baterai
         WHERE id = ? FOR UPDATE"
    );

    $cek->bind_param("i", $baterai_id);
    $cek->execute();

    $result = $cek->get_result();

    if ($result->num_rows === 0) {
        $conn->rollback();

        respon(
            false,
            "Data baterai tidak ditemukan",
            404
        );
    }

    $baterai = $result->fetch_assoc();

    // Menyimpan hasil pengecekan

    $sql = "INSERT INTO pengecekan
            (baterai_id, hasil, catatan)
            VALUES (?, ?, ?)";

    $stmt = $conn->prepare($sql);

    $stmt->bind_param(
        "iss",
        $baterai_id,
        $hasil,
        $catatan
    );

    $stmt->execute();

    // Memperbarui status baterai

    $update = $conn->prepare(
        "UPDATE baterai
         SET status = ?
         WHERE id = ?"
    );

    $update->bind_param(
        "si",
        $hasil,
        $baterai_id
    );

    $update->execute();

    // Menyimpan aktivitas ke riwayat

    $aktivitas = "Pengecekan Baterai";

    $keterangan = "Pengecekan baterai " .
                  $baterai['kode_baterai'] .
                  " - " .
                  $baterai['merek'] .
                  ". Status sebelumnya: " .
                  $baterai['status'] .
                  ". Status terbaru: " .
                  $hasil .
                  ". Catatan: " .
                  $catatan;

    $riwayat = $conn->prepare(
        "INSERT INTO riwayat
         (baterai_id, aktivitas, keterangan)
         VALUES (?, ?, ?)"
    );

    $riwayat->bind_param(
        "iss",
        $baterai_id,
        $aktivitas,
        $keterangan
    );

    $riwayat->execute();

    $conn->commit();

    respon(
        true,
        "Pengecekan berhasil disimpan dan status baterai diperbarui",
        201
    );

} catch (Throwable $e) {

    $conn->rollback();

    error_log($e->getMessage());

    respon(
        false,
        "Gagal menyimpan hasil pengecekan",
        500
    );
}
