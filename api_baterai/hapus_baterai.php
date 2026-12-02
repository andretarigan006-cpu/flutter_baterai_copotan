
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

$id = filter_var(
    $data['id'] ?? null,
    FILTER_VALIDATE_INT
);

if (!$id || $id <= 0) {
    respon(false, "ID baterai tidak valid", 400);
}

try {

    $conn->begin_transaction();

    // Memeriksa data baterai

    $cek = $conn->prepare(
        "SELECT id, kode_baterai, merek, model
         FROM baterai WHERE id = ? FOR UPDATE"
    );

    $cek->bind_param("i", $id);
    $cek->execute();

    $hasil = $cek->get_result();

    if ($hasil->num_rows === 0) {
        $conn->rollback();

        respon(false, "Data baterai tidak ditemukan", 404);
    }

    $baterai = $hasil->fetch_assoc();

    // Memeriksa riwayat pengecekan

    $cek_pengecekan = $conn->prepare(
        "SELECT COUNT(*) AS jumlah
         FROM pengecekan WHERE baterai_id = ?"
    );

    $cek_pengecekan->bind_param("i", $id);
    $cek_pengecekan->execute();

    $pemeriksaan = $cek_pengecekan
        ->get_result()
        ->fetch_assoc();

    if ($pemeriksaan['jumlah'] > 0) {
        $conn->rollback();

        respon(
            false,
            "Baterai memiliki data pengecekan dan tidak dapat dihapus",
            409
        );
    }

    // Melepaskan hubungan riwayat lama
    // tanpa menghapus catatan aktivitas

    $update_riwayat = $conn->prepare(
        "UPDATE riwayat
         SET baterai_id = NULL
         WHERE baterai_id = ?"
    );

    $update_riwayat->bind_param("i", $id);
    $update_riwayat->execute();

    // Menghapus data baterai

    $hapus = $conn->prepare(
        "DELETE FROM baterai WHERE id = ?"
    );

    $hapus->bind_param("i", $id);
    $hapus->execute();

    // Mencatat aktivitas penghapusan

    $aktivitas = "Hapus Baterai";

    $keterangan = "Menghapus baterai " .
                  $baterai['kode_baterai'] . " - " .
                  $baterai['merek'] . " - " .
                  $baterai['model'];

    $riwayat = $conn->prepare(
        "INSERT INTO riwayat
         (baterai_id, aktivitas, keterangan)
         VALUES (NULL, ?, ?)"
    );

    $riwayat->bind_param(
        "ss",
        $aktivitas,
        $keterangan
    );

    $riwayat->execute();

    $conn->commit();

    respon(true, "Data baterai berhasil dihapus");

} catch (Throwable $e) {

    $conn->rollback();

    error_log($e->getMessage());

    respon(false, "Gagal menghapus data baterai", 500);
}
?>
