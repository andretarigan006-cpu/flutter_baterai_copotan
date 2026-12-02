
<?php

header("Access-Control-Allow-Origin: *");
header("Access-Control-Allow-Methods: POST, OPTIONS");
header("Access-Control-Allow-Headers: Content-Type");
header("Content-Type: application/json; charset=UTF-8");

if ($_SERVER["REQUEST_METHOD"] === "OPTIONS") {
    http_response_code(204);
    exit;
}

require_once __DIR__ . "/koneksi.php";

if ($_SERVER["REQUEST_METHOD"] !== "POST") {
    http_response_code(405);
    echo json_encode([
        "success" => false,
        "message" => "Gunakan metode POST"
    ]);
    exit;
}

$data = json_decode(file_get_contents("php://input"), true);

$username = trim($data["username"] ?? "");
$password = $data["password"] ?? "";

if ($username === "" || $password === "") {
    echo json_encode([
        "success" => false,
        "message" => "Username dan password wajib diisi"
    ]);
    exit;
}

$sql = "SELECT id, nama_lengkap, username, password, role
        FROM pengguna WHERE username = ?";

$stmt = $conn->prepare($sql);
$stmt->bind_param("s", $username);
$stmt->execute();

$result = $stmt->get_result();
$user = $result->fetch_assoc();

if ($user && password_verify($password, $user["password"])) {

    echo json_encode([
        "success" => true,
        "message" => "Login berhasil",
        "user" => [
            "id" => $user["id"],
            "nama_lengkap" => $user["nama_lengkap"],
            "username" => $user["username"],
            "role" => $user["role"]
        ]
    ]);

} else {

    http_response_code(401);

    echo json_encode([
        "success" => false,
        "message" => "Username atau password salah"
    ]);
}

$stmt->close();
$conn->close();
