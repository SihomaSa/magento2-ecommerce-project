#!/usr/bin/env bash
# ============================================================
# scripts/dev-commands.sh — Magento 2 developer quick-reference
# Source this file or run individual functions directly.
# ============================================================

MAGENTO_ROOT="${MAGENTO_ROOT:-$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)/magento2}"
PHP="${PHP:-php}"
M2="${PHP} ${MAGENTO_ROOT}/bin/magento"

# ── Cache ──────────────────────────────────────────────────
m2_cache_flush()   { $M2 cache:flush; }
m2_cache_clean()   { $M2 cache:clean; }
m2_cache_disable() { $M2 cache:disable; }
m2_cache_enable()  { $M2 cache:enable; }

# ── Compilation / deployment ───────────────────────────────
m2_compile()  { $M2 setup:di:compile; }
m2_upgrade()  { $M2 setup:upgrade; }
m2_static()   { $M2 setup:static-content:deploy -f en_US es_ES; }

m2_full_deploy() {
    echo "Running full deployment sequence..."
    $M2 maintenance:enable
    $M2 setup:upgrade
    $M2 setup:di:compile
    $M2 setup:static-content:deploy -f en_US es_ES
    $M2 cache:flush
    $M2 maintenance:disable
    echo "Done."
}

# ── Indexing ───────────────────────────────────────────────
m2_reindex()       { $M2 indexer:reindex; }
m2_index_status()  { $M2 indexer:status; }
m2_index_reset()   { $M2 indexer:reset; }
m2_index_set_schedule() {
    $M2 indexer:set-mode schedule \
        catalog_category_flat \
        catalog_product_flat \
        catalog_product_price \
        cataloginventory_stock \
        catalogsearch_fulltext
    echo "Indexers set to 'schedule' mode."
}

# ── Module management ──────────────────────────────────────
m2_module_list()       { $M2 module:status; }
m2_module_enable()     { $M2 module:enable "$1" && m2_upgrade; }
m2_module_disable()    { $M2 module:disable "$1" && m2_upgrade; }

# ── Store configuration shortcuts ─────────────────────────
m2_enable_dev_mode() {
    $M2 deploy:mode:set developer
    $M2 config:set dev/debug/debug_logging 1
    $M2 config:set dev/js/merge_files 0
    $M2 config:set dev/css/merge_css_files 0
    $M2 cache:flush
    echo "Developer mode enabled."
}

m2_enable_production() {
    $M2 deploy:mode:set production
    $M2 config:set dev/debug/debug_logging 0
    $M2 config:set dev/js/merge_files 1
    $M2 config:set dev/js/minify_files 1
    $M2 config:set dev/css/merge_css_files 1
    $M2 config:set dev/css/minify_files 1
    m2_full_deploy
    echo "Production mode enabled."
}

# ── Cron ──────────────────────────────────────────────────
m2_cron_install()  { $M2 cron:install; crontab -l; }
m2_cron_remove()   { $M2 cron:remove; }
m2_cron_run()      { $M2 cron:run; }

# ── Customer / order helpers ──────────────────────────────
m2_customer_list() {
    mysql -u magento -pmagento_password magento2_ecommerce \
        -e "SELECT entity_id, email, firstname, lastname, created_at FROM customer_entity ORDER BY created_at DESC LIMIT 20;"
}

m2_order_list() {
    mysql -u magento -pmagento_password magento2_ecommerce \
        -e "SELECT entity_id, increment_id, status, grand_total, created_at FROM sales_order ORDER BY created_at DESC LIMIT 20;"
}

# ── Useful log tail shortcuts ─────────────────────────────
m2_log_system()    { tail -f "${MAGENTO_ROOT}/var/log/system.log"; }
m2_log_exception() { tail -f "${MAGENTO_ROOT}/var/log/exception.log"; }
m2_log_debug()     { tail -f "${MAGENTO_ROOT}/var/log/debug.log"; }
m2_log_module()    { tail -f "${MAGENTO_ROOT}/var/log/ecommerce_module.log"; }

# ── Database backup ───────────────────────────────────────
m2_db_backup() {
    BACKUP_FILE="backup_$(date +%Y%m%d_%H%M%S).sql.gz"
    mysqldump -u magento -pmagento_password magento2_ecommerce | gzip > "${BACKUP_FILE}"
    echo "Database backed up to ${BACKUP_FILE}"
}

m2_db_restore() {
    local file="${1:?Usage: m2_db_restore <file.sql.gz>}"
    gunzip -c "${file}" | mysql -u magento -pmagento_password magento2_ecommerce
    echo "Database restored from ${file}"
}

# ── Redis flush ───────────────────────────────────────────
m2_redis_flush() {
    redis-cli FLUSHALL
    echo "Redis flushed."
}

# ── Print all available commands ─────────────────────────
m2_help() {
    echo ""
    echo "  Available m2_* helper functions:"
    grep -E '^m2_[a-z_]+\(\)' "${BASH_SOURCE[0]}" \
        | sed 's/() {.*//' \
        | sed 's/^/    /'
    echo ""
}

echo "Magento 2 dev helpers loaded. Run m2_help for a list of commands."
