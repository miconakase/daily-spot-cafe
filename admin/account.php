<?php require_once 'auth/auth_check.php'; ?>
<?php
// auth_check.php already blocks cross-site POSTs, so no CSRF token is needed here
require_once '../src/controller/UserDetailsController.php';
require_once '../src/controller/UserController.php';

$userId = (int) $_SESSION['user_id'];
$detailsCtrl = new UserDetailsController();
$profileResult = null;
$passwordResult = null;

if ($_SERVER['REQUEST_METHOD'] === 'POST') {
    $action = $_POST['action'] ?? '';

    if ($action === 'profile') {
        // This form has no middle name or suffix, so keep the stored ones
        $current = $detailsCtrl->show($userId) ?: [];
        $data = [
            'first_name'   => $_POST['first_name'] ?? '',
            'last_name'    => $_POST['last_name'] ?? '',
            'email'        => $_POST['email'] ?? '',
            'phone_number' => $_POST['phone_number'] ?? '',
            'middle_name'  => $current['middle_name'] ?? '',
            'suffix'       => $current['suffix'] ?? '',
        ];
        $profileResult = $detailsCtrl->updateProfile($userId, $data);
        if ($profileResult['success']) {
            // Keep the top bar and this page in sync with what was saved
            foreach (['first_name', 'last_name', 'email', 'phone_number'] as $f) {
                $_SESSION[$f] = trim($data[$f]);
            }
            $_SESSION['full_name'] = trim($_SESSION['first_name'] . ' ' . $_SESSION['last_name']);
        }
    } elseif ($action === 'password') {
        if (strlen($_POST['new_password'] ?? '') < 8) {
            $passwordResult = ['success' => false, 'message' => 'New password must be at least 8 characters.'];
        } elseif (($_POST['new_password'] ?? '') !== ($_POST['confirm_password'] ?? '')) {
            $passwordResult = ['success' => false, 'message' => 'New passwords do not match.'];
        } else {
            $passwordResult = (new UserController())->changePassword($userId, $_POST['current_password'] ?? '', $_POST['new_password']);
        }
    }
}

// After a failed save, show what was typed instead of the saved values
$field = function ($name) use ($profileResult) {
    $value = ($profileResult && !$profileResult['success']) ? ($_POST[$name] ?? '') : ($_SESSION[$name] ?? '');
    return htmlspecialchars($value);
};

function accountAlert($result)
{
    if (!$result) {
        return '';
    }
    $class = $result['success'] ? 'alert-success' : 'alert-danger';
    return '<div class="alert ' . $class . ' py-2 small" role="alert">' . htmlspecialchars($result['message']) . '</div>';
}
?>
<!doctype html>
<html lang="en">
<head>
    <meta charset="utf-8">
    <meta name="viewport" content="width=device-width, initial-scale=1">
    <title>My Account | Daily Spot Cafe</title>
    <link href="https://cdn.jsdelivr.net/npm/bootstrap@5.3.2/dist/css/bootstrap.min.css" rel="stylesheet">
    <link href="https://cdn.jsdelivr.net/npm/bootstrap-icons@1.10.5/font/bootstrap-icons.css" rel="stylesheet">
    <link href="../src/assets/css/admin/admin-dashboard.css" rel="stylesheet">
    <link href="../src/assets/css/admin/left-side-bar.css" rel="stylesheet">
    <link href="../src/assets/css/admin/top-navbar.css" rel="stylesheet">
    <script>if(localStorage.getItem('sidebarCollapsed')==='true')document.documentElement.classList.add('sidebar-collapsed');</script>
</head>
<body>
    <div class="dashboard-app">
        <?php $adminPage = 'account'; include __DIR__ . '/includes/sidebar.php'; ?>

        <div class="dashboard-wrapper">
            <?php include __DIR__ . '/includes/topbar.php'; ?>

            <main class="dashboard-main">
                <div class="row g-4">
                    <div class="col-lg-8">
                        <div class="account-profile-card">
                            <div class="account-header-bg"></div>
                            <form method="post" class="account-profile-info">
                                <input type="hidden" name="action" value="profile">
                                <div class="account-avatar-wrapper">
                                    <div class="account-avatar-lg"><?php 
                                        $names = explode(' ', trim($_SESSION['full_name'] ?? ''));
                                        $initials = !empty($names[0]) ? strtoupper(substr($names[0], 0, 1)) : '';
                                        if (count($names) > 1) {
                                            $initials .= strtoupper(substr(end($names), 0, 1));
                                        }
                                        echo htmlspecialchars($initials);
                                    ?></div>
                                    <button type="button" class="account-avatar-edit">
                                        <i class="bi bi-camera-fill"></i>
                                    </button>
                                </div>
                                <div class="d-flex flex-column flex-md-row justify-content-between align-items-start align-items-md-center gap-3">
                                    <div>
                                        <h2 class="account-name"><?php echo htmlspecialchars($_SESSION['full_name']); ?></h2>
                                        <span class="account-role-badge">Administrator</span>
                                    </div>
                                    <button type="submit" class="btn btn-primary btn-update">
                                        <i class="bi bi-check2-circle me-2"></i>Save Changes
                                    </button>
                                </div>

                                <div class="mt-4"><?= accountAlert($profileResult) ?></div>

                                <div class="mt-4">
                                    <h3 class="account-section-title">
                                        <i class="bi bi-person-lines-fill"></i>
                                        Personal Information
                                    </h3>
                                    <div class="account-info-grid">
                                        <div class="form-group">
                                            <label class="form-label-custom" for="first_name">First Name</label>
                                            <input type="text" id="first_name" name="first_name" class="form-control form-control-custom" maxlength="100" required value="<?= $field('first_name') ?>">
                                        </div>
                                        <div class="form-group">
                                            <label class="form-label-custom" for="last_name">Last Name</label>
                                            <input type="text" id="last_name" name="last_name" class="form-control form-control-custom" maxlength="100" required value="<?= $field('last_name') ?>">
                                        </div>
                                        <div class="form-group">
                                            <label class="form-label-custom" for="email">Email Address</label>
                                            <input type="email" id="email" name="email" class="form-control form-control-custom" maxlength="255" required value="<?= $field('email') ?>">
                                        </div>
                                        <div class="form-group">
                                            <label class="form-label-custom" for="phone_number">Phone Number</label>
                                            <input type="tel" id="phone_number" name="phone_number" class="form-control form-control-custom" maxlength="20"
                                                   placeholder="0917 123 4567" pattern="<?= UserDetails::PHONE_PATTERN ?>" title="<?= UserDetails::PHONE_HINT ?>"
                                                   value="<?= $field('phone_number') ?>">
                                        </div>
                                    </div>
                                </div>
                            </form>
                        </div>
                    </div>

                    <div class="col-lg-4">
                        <form method="post" class="security-card">
                            <input type="hidden" name="action" value="password">
                            <h3 class="account-section-title">
                                <i class="bi bi-shield-lock-fill"></i>
                                Account Security
                            </h3>
                            <p class="text-muted small mb-4">Update your password to keep your account secure.</p>
                            <?= accountAlert($passwordResult) ?>

                            <div class="form-group mb-3">
                                <label class="form-label-custom" for="current_password">Current Password</label>
                                <input type="password" id="current_password" name="current_password" class="form-control form-control-custom" placeholder="••••••••" autocomplete="current-password" required>
                            </div>

                            <div class="form-group mb-3">
                                <label class="form-label-custom" for="new_password">New Password</label>
                                <input type="password" id="new_password" name="new_password" class="form-control form-control-custom" placeholder="Min. 8 characters" minlength="8" autocomplete="new-password" required>
                                <div class="password-requirement">
                                    <i class="bi bi-circle-fill"></i> At least 8 characters long
                                </div>
                            </div>

                            <div class="form-group mb-4">
                                <label class="form-label-custom" for="confirm_password">Confirm New Password</label>
                                <input type="password" id="confirm_password" name="confirm_password" class="form-control form-control-custom" placeholder="••••••••" minlength="8" autocomplete="new-password" required>
                            </div>

                            <button type="submit" class="btn btn-outline-dark w-100 btn-update">
                                Update Password
                            </button>
                        </form>
                    </div>
                </div>
            </main>
        </div>
    </div>

    <script src="../src/assets/javascript/admin/left-side-bar.js?v=5"></script>
    <script src="../src/assets/javascript/admin/top-navbar.js"></script>

    <script src="https://cdn.jsdelivr.net/npm/bootstrap@5.3.2/dist/js/bootstrap.bundle.min.js"></script>
</body>
</html>
