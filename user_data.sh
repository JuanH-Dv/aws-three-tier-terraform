#!/bin/bash
dnf install -y httpd php php-mysqlnd
systemctl start httpd
systemctl enable httpd

# Write instance metadata
TOKEN=$(curl -s -X PUT "http://169.254.169.254/latest/api/token" -H "X-aws-ec2-metadata-token-ttl-seconds: 21600")
INSTANCE_ID=$(curl -s -H "X-aws-ec2-metadata-token: $TOKEN" http://169.254.169.254/latest/meta-data/instance-id)
PRIVATE_IP=$(curl -s -H "X-aws-ec2-metadata-token: $TOKEN" http://169.254.169.254/latest/meta-data/local-ipv4)
AZ=$(curl -s -H "X-aws-ec2-metadata-token: $TOKEN" http://169.254.169.254/latest/meta-data/placement/availability-zone)

# Create PHP application
cat > /var/www/html/index.php << 'PHPEOF'
<?php
$instance_id = "<?php echo '$${INSTANCE_ID}'; ?>";
$private_ip = "<?php echo '$${PRIVATE_IP}'; ?>";
$az = "<?php echo '$${AZ}'; ?>";
PHPEOF

# Overwrite with actual PHP file
cat > /var/www/html/index.php << PHPEOF
<?php
\$instance_id = "$INSTANCE_ID";
\$private_ip = "$PRIVATE_IP";
\$az = "$AZ";

\$db_host = "${db_host}";
\$db_user = "${db_user}";
\$db_pass = "${db_password}";
\$db_name = "${db_name}";

\$conn = new mysqli(\$db_host, \$db_user, \$db_pass, \$db_name);
\$db_connected = !\$conn->connect_error;
\$db_status = \$db_connected ? "Connected" : "Disconnected: " . \$conn->connect_error;

if (\$db_connected) {
    \$conn->query("CREATE TABLE IF NOT EXISTS messages (
        id INT AUTO_INCREMENT PRIMARY KEY,
        name VARCHAR(100) NOT NULL,
        message TEXT NOT NULL,
        created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
    )");

    \$result = \$conn->query("SELECT COUNT(*) as cnt FROM messages");
    \$row = \$result->fetch_assoc();
    if (\$row['cnt'] == 0) {
        \$conn->query("INSERT INTO messages (name, message) VALUES
            ('Alice', 'Hello from the three-tier architecture!'),
            ('Bob', 'This data lives in the isolated RDS database tier.'),
            ('Charlie', 'Security groups ensure only the app tier can reach me.')");
    }

    if (\$_SERVER['REQUEST_METHOD'] === 'POST') {
        if (isset(\$_POST['action'])) {
            if (\$_POST['action'] === 'add') {
                \$stmt = \$conn->prepare("INSERT INTO messages (name, message) VALUES (?, ?)");
                \$stmt->bind_param("ss", \$_POST['name'], \$_POST['message']);
                \$stmt->execute();
            } elseif (\$_POST['action'] === 'edit') {
                \$stmt = \$conn->prepare("UPDATE messages SET name = ?, message = ? WHERE id = ?");
                \$stmt->bind_param("ssi", \$_POST['name'], \$_POST['message'], \$_POST['id']);
                \$stmt->execute();
            } elseif (\$_POST['action'] === 'delete') {
                \$stmt = \$conn->prepare("DELETE FROM messages WHERE id = ?");
                \$stmt->bind_param("i", \$_POST['id']);
                \$stmt->execute();
            }
        }
        header("Location: /");
        exit;
    }

    \$messages = \$conn->query("SELECT * FROM messages ORDER BY created_at DESC");
}

\$edit_id = isset(\$_GET['edit']) ? (int)\$_GET['edit'] : 0;
\$edit_row = null;
if (\$edit_id > 0 && \$db_connected) {
    \$stmt = \$conn->prepare("SELECT * FROM messages WHERE id = ?");
    \$stmt->bind_param("i", \$edit_id);
    \$stmt->execute();
    \$edit_row = \$stmt->get_result()->fetch_assoc();
}
?>
<!DOCTYPE html>
<html>
<head>
    <title>Three-Tier App</title>
    <style>
        body { font-family: Arial, sans-serif; max-width: 900px; margin: 40px auto; padding: 0 20px; }
        .info-grid { display: grid; grid-template-columns: 1fr 1fr; gap: 15px; margin-bottom: 30px; }
        .info-card { background: #f8f9fa; border: 1px solid #dee2e6; border-radius: 8px; padding: 15px; }
        .info-card h3 { margin: 0 0 5px 0; font-size: 14px; color: #6c757d; }
        .info-card p { margin: 0; font-size: 16px; font-weight: bold; }
        .status-connected { color: #28a745; }
        .status-disconnected { color: #dc3545; }
        table { width: 100%; border-collapse: collapse; margin-bottom: 20px; }
        th, td { padding: 10px; text-align: left; border-bottom: 1px solid #dee2e6; }
        th { background: #f8f9fa; }
        form { background: #f8f9fa; padding: 20px; border-radius: 8px; margin-bottom: 20px; }
        input, textarea { width: 100%; padding: 8px; margin: 5px 0 15px 0; border: 1px solid #ced4da; border-radius: 4px; box-sizing: border-box; }
        button { padding: 8px 16px; border: none; border-radius: 4px; cursor: pointer; }
        .btn-primary { background: #007bff; color: white; }
        .btn-danger { background: #dc3545; color: white; }
        .btn-sm { padding: 4px 10px; font-size: 13px; }
    </style>
</head>
<body>
    <h1>Three-Tier Architecture Dashboard</h1>

    <div class="info-grid">
        <div class="info-card">
            <h3>Instance ID</h3>
            <p><?= htmlspecialchars(\$instance_id) ?></p>
        </div>
        <div class="info-card">
            <h3>Private IP</h3>
            <p><?= htmlspecialchars(\$private_ip) ?></p>
        </div>
        <div class="info-card">
            <h3>Availability Zone</h3>
            <p><?= htmlspecialchars(\$az) ?></p>
        </div>
        <div class="info-card">
            <h3>RDS Connection</h3>
            <p class="<?= \$db_connected ? 'status-connected' : 'status-disconnected' ?>"><?= htmlspecialchars(\$db_status) ?></p>
        </div>
    </div>

    <?php if (\$db_connected): ?>
    <h2><?= \$edit_row ? 'Edit Record' : 'Add New Record' ?></h2>
    <form method="POST">
        <input type="hidden" name="action" value="<?= \$edit_row ? 'edit' : 'add' ?>">
        <?php if (\$edit_row): ?>
            <input type="hidden" name="id" value="<?= \$edit_row['id'] ?>">
        <?php endif; ?>
        <label>Name:</label>
        <input type="text" name="name" value="<?= htmlspecialchars(\$edit_row['name'] ?? '') ?>" required>
        <label>Message:</label>
        <textarea name="message" rows="3" required><?= htmlspecialchars(\$edit_row['message'] ?? '') ?></textarea>
        <button type="submit" class="btn-primary"><?= \$edit_row ? 'Update' : 'Add' ?> Record</button>
        <?php if (\$edit_row): ?>
            <a href="/" style="margin-left:10px;">Cancel</a>
        <?php endif; ?>
    </form>

    <h2>Messages (from RDS)</h2>
    <table>
        <tr><th>ID</th><th>Name</th><th>Message</th><th>Created</th><th>Actions</th></tr>
        <?php while(\$row = \$messages->fetch_assoc()): ?>
        <tr>
            <td><?= \$row['id'] ?></td>
            <td><?= htmlspecialchars(\$row['name']) ?></td>
            <td><?= htmlspecialchars(\$row['message']) ?></td>
            <td><?= \$row['created_at'] ?></td>
            <td>
                <a href="?edit=<?= \$row['id'] ?>"><button type="button" class="btn-primary btn-sm">Edit</button></a>
                <form method="POST" style="display:inline;background:none;padding:0;margin:0;">
                    <input type="hidden" name="action" value="delete">
                    <input type="hidden" name="id" value="<?= \$row['id'] ?>">
                    <button type="submit" class="btn-danger btn-sm" onclick="return confirm('Delete this record?')">Delete</button>
                </form>
            </td>
        </tr>
        <?php endwhile; ?>
    </table>
    <?php endif; ?>
</body>
</html>
PHPEOF

# Remove default Apache welcome page
rm -f /var/www/html/index.html

# Restart Apache to load PHP
systemctl restart httpd
