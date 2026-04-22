#!/usr/bin/env bash
# ============================================================
# Magento 2 E-commerce Project — Automated Install Script
# Usage: chmod +x scripts/install.sh && ./scripts/install.sh
# Override defaults by exporting env vars before running.
# ============================================================
set -euo pipefail

RED='\033[0;31m'; GREEN='\033[0;32m'; YELLOW='\033[1;33m'
BLUE='\033[0;34m'; BOLD='\033[1m'; NC='\033[0m'

log_info()    { echo -e "${BLUE}[INFO]${NC}    $1"; }
log_success() { echo -e "${GREEN}[OK]${NC}      $1"; }
log_warning() { echo -e "${YELLOW}[WARN]${NC}    $1"; }
log_error()   { echo -e "${RED}[ERROR]${NC}   $1"; exit 1; }
log_section() { echo -e "\n${BOLD}${BLUE}━━━ $1 ━━━${NC}\n"; }

# ── Configurable defaults ──────────────────────────────────
MAGENTO_VERSION="${MAGENTO_VERSION:-2.4.7}"
PHP_MIN_VERSION="${PHP_MIN_VERSION:-8.2}"
MYSQL_MIN_VERSION="${MYSQL_MIN_VERSION:-8.0}"
PROJECT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
MAGENTO_ROOT="${MAGENTO_ROOT:-$PROJECT_DIR/magento2}"

DB_NAME="${DB_NAME:-magento2_ecommerce}"
DB_USER="${DB_USER:-magento}"
DB_PASS="${DB_PASS:-magento_password}"

MAGENTO_BASE_URL="${MAGENTO_BASE_URL:-http://localhost/}"
ADMIN_FIRSTNAME="${ADMIN_FIRSTNAME:-Admin}"
ADMIN_LASTNAME="${ADMIN_LASTNAME:-User}"
ADMIN_EMAIL="${ADMIN_EMAIL:-admin@example.com}"
ADMIN_USER="${ADMIN_USER:-admin}"
ADMIN_PASS="${ADMIN_PASS:-Admin@123456}"
# ──────────────────────────────────────────────────────────

log_section "Magento 2 E-commerce Project Installer v${MAGENTO_VERSION}"

# ── Step 1: System requirements ───────────────────────────
log_section "Step 1: Checking System Requirements"

check_command() {
    command -v "$1" &>/dev/null \
        && log_success "$1 found ($(command -v "$1"))" \
        || log_error "$1 is required but not installed."
}

check_version() {
    local name="$1" current="$2" required="$3"
    if [ "$(printf '%s\n' "$required" "$current" | sort -V | head -n1)" = "$required" ]; then
        log_success "$name $current meets minimum ($required)"
    else
        log_error "$name $current is below required $required"
    fi
}

check_command php
check_command composer
check_command mysql
check_command git

check_version "PHP"   "$(php -r "echo PHP_VERSION;")" "$PHP_MIN_VERSION"
check_version "MySQL" "$(mysql --version | grep -oP '\d+\.\d+\.\d+' | head -1)" "$MYSQL_MIN_VERSION"

log_section "Step 1b: Checking PHP Extensions"
REQUIRED_EXTENSIONS=(bcmath ctype curl dom gd hash iconv intl mbstring openssl pdo_mysql simplexml soap xsl zip)
for ext in "${REQUIRED_EXTENSIONS[@]}"; do
    php -m | grep -q "^${ext}$" \
        && log_success "php-${ext}" \
        || log_error "Missing PHP extension: ${ext}  →  sudo apt install php-${ext}"
done

# ── Step 2: Database ───────────────────────────────────────
log_section "Step 2: Setting Up Database"
mysql -u root -e "
    CREATE DATABASE IF NOT EXISTS \`${DB_NAME}\` CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
    CREATE USER  IF NOT EXISTS '${DB_USER}'@'localhost' IDENTIFIED BY '${DB_PASS}';
    GRANT ALL PRIVILEGES ON \`${DB_NAME}\`.* TO '${DB_USER}'@'localhost';
    FLUSH PRIVILEGES;
" 2>/dev/null && log_success "Database '${DB_NAME}' ready" \
             || log_warning "Auto-create failed — ensure '${DB_NAME}' exists manually."

# ── Step 3: Download Magento ───────────────────────────────
log_section "Step 3: Downloading Magento ${MAGENTO_VERSION}"
if [ ! -d "${MAGENTO_ROOT}" ]; then
    composer create-project \
        --repository-url=https://repo.magento.com/ \
        "magento/project-community-edition:${MAGENTO_VERSION}" \
        "${MAGENTO_ROOT}" --no-interaction
    log_success "Magento downloaded to ${MAGENTO_ROOT}"
else
    log_warning "Directory already exists at ${MAGENTO_ROOT} — skipping download."
fi
cd "${MAGENTO_ROOT}"

# ── Step 4: Install Magento ────────────────────────────────
log_section "Step 4: Running Magento Installation"
php bin/magento setup:install \
    --base-url="${MAGENTO_BASE_URL}" \
    --db-host="localhost" \
    --db-name="${DB_NAME}" \
    --db-user="${DB_USER}" \
    --db-password="${DB_PASS}" \
    --admin-firstname="${ADMIN_FIRSTNAME}" \
    --admin-lastname="${ADMIN_LASTNAME}" \
    --admin-email="${ADMIN_EMAIL}" \
    --admin-user="${ADMIN_USER}" \
    --admin-password="${ADMIN_PASS}" \
    --language="en_US" \
    --currency="USD" \
    --timezone="America/Chicago" \
    --use-rewrites="1" \
    --search-engine="opensearch" \
    --opensearch-host="localhost" \
    --opensearch-port="9200" \
    --backend-frontname="admin_secure"
log_success "Magento base installation complete"

# ── Step 5: Deploy custom module ──────────────────────────
log_section "Step 5: Installing Custom Module"
MODULE_SRC="${PROJECT_DIR}/src/app/code/Vendor/EcommerceModule"
MODULE_DEST="${MAGENTO_ROOT}/app/code/Vendor/EcommerceModule"
if [ -d "${MODULE_SRC}" ]; then
    mkdir -p "${MODULE_DEST}"
    cp -r "${MODULE_SRC}/." "${MODULE_DEST}/"
    log_success "Module copied to ${MODULE_DEST}"
fi

# ── Step 6: Enable & compile ───────────────────────────────
log_section "Step 6: Enabling Module & Compiling"
php bin/magento module:enable Vendor_EcommerceModule
php bin/magento setup:upgrade
php bin/magento setup:di:compile
php bin/magento setup:static-content:deploy -f en_US
log_success "Module enabled and compiled"

# ── Step 7: Configure OpenSearch ──────────────────────────
log_section "Step 7: Search Engine"
php bin/magento config:set catalog/search/engine "opensearch"
php bin/magento config:set catalog/search/opensearch_server_hostname "localhost"
php bin/magento config:set catalog/search/opensearch_server_port "9200"
log_success "OpenSearch configured"

# ── Step 8: Performance tuning ────────────────────────────
log_section "Step 8: Performance Optimizations"
php bin/magento config:set system/full_page_cache/caching_application 2  # Varnish FPC
php bin/magento config:set dev/js/merge_files 1
php bin/magento config:set dev/js/minify_files 1
php bin/magento config:set dev/css/merge_css_files 1
php bin/magento config:set dev/css/minify_files 1
php bin/magento cache:flush
php bin/magento cache:enable
log_success "Performance settings applied"

# ── Step 9: Reindex ────────────────────────────────────────
log_section "Step 9: Reindexing"
php bin/magento indexer:reindex
log_success "All indexers updated"

# ── Summary ────────────────────────────────────────────────
log_section "Installation Complete"
echo -e "${GREEN}${BOLD}"
printf "  ✓  Magento %-10s installed\n" "${MAGENTO_VERSION}"
printf "  ✓  Module Vendor_EcommerceModule active\n"
printf "  ✓  Database: %s\n" "${DB_NAME}"
echo ""
printf "  Store URL : %s\n"       "${MAGENTO_BASE_URL}"
printf "  Admin URL : %sadmin_secure\n" "${MAGENTO_BASE_URL}"
printf "  Admin user: %s\n"       "${ADMIN_USER}"
echo -e "${NC}"
echo -e "${YELLOW}Recommended next steps:${NC}"
echo "  1. Point web server document root to ${MAGENTO_ROOT}/pub"
echo "  2. Configure Redis: bin/magento setup:config:set --cache-backend=redis"
echo "  3. Set up cron: bin/magento cron:install"
echo "  4. Enable Varnish full-page cache in Admin > Stores > Config > Advanced > System"
echo "  5. Review app/etc/env.php and set production mode: bin/magento deploy:mode:set production"
