# Magento 2 E-commerce Project

> **`Vendor_EcommerceModule`** — Professional Magento 2 custom module starter kit for senior e-commerce developers (2+ years Magento 2 experience required).

---

## Stack

| Layer | Technology | Version |
|---|---|---|
| Platform | Magento Community Edition | 2.4.7 |
| Language | PHP | 8.2+ |
| Database | MySQL | 8.0 |
| Cache / Session | Redis | 7.2 |
| Full-Page Cache | Varnish | 7.4 |
| Search | OpenSearch | 2.11 |
| Frontend | jQuery · Knockout.js · HTML5/CSS3 | Magento standard |
| Tests | PHPUnit | 10.x |
| CI/CD | GitHub Actions | — |
| Dev Environment | Docker Compose | — |

---

## Project Structure

```
magento2-ecommerce-project/
├── .github/workflows/ci.yml              # CI: lint → unit → integration → Docker build
├── docker/
│   ├── docker-compose.yml                # Full dev stack (7 services)
│   ├── nginx/default.conf                # Nginx config for Magento 2
│   ├── php/Dockerfile                    # PHP 8.2-FPM + all M2 extensions
│   ├── php/php.ini                       # Tuned (OPcache JIT, 756M memory)
│   ├── mysql/init.sql                    # InnoDB performance tuning
│   └── varnish/default.vcl              # Varnish 7 VCL (Magento-ready)
├── src/app/code/Vendor/EcommerceModule/
│   ├── Block/Product/Featured.php        # Frontend block
│   ├── Controller/Index/Index.php        # Route: GET /ecommerce/index/index
│   ├── Model/ProductManager.php          # Repository-pattern product operations
│   ├── Model/Api/ExternalApiClient.php   # HTTP client for ERP/PIM/payment APIs
│   ├── Plugin/ProductPlugin.php          # After-save interceptor
│   ├── Setup/InstallSchema.php           # Creates 2 custom DB tables
│   ├── etc/module.xml                    # Module declaration
│   ├── etc/di.xml                        # DI configuration
│   ├── etc/frontend/routes.xml           # Frontend routes
│   └── view/frontend/
│       ├── templates/product/featured.phtml
│       ├── web/js/ecommerce-module.js    # Knockout.js ViewModel + jQuery widget
│       └── web/css/ecommerce-module.css
├── tests/
│   ├── Unit/Model/ProductManagerTest.php
│   └── Integration/Model/ProductManagerIntegrationTest.php
├── scripts/
│   ├── install.sh                        # Automated install + module deployment
│   └── dev-commands.sh                   # Shell helpers: cache, index, deploy, logs
├── composer.json
└── phpunit.xml
```

---

## Quick Start

### Option A — Docker (recommended)

```bash
git clone <repo-url> magento2-ecommerce-project
cd magento2-ecommerce-project/docker
docker-compose up -d
docker-compose ps    # verify all services are healthy
```

### Option B — Bare Metal

```bash
# Prerequisites: PHP 8.2, Composer 2, MySQL 8, OpenSearch 2, Redis 7
chmod +x scripts/install.sh
./scripts/install.sh
```

Override defaults via environment variables:

```bash
export DB_NAME=my_store DB_USER=myuser DB_PASS=secret
export MAGENTO_BASE_URL=https://mystore.com/
./scripts/install.sh
```

---

## Database Tables

### `vendor_ecommerce_product_analytics`
Tracks views, add-to-cart events, and purchases per product with a FK to `catalog_product_entity`.

### `vendor_ecommerce_custom_pricing`
Per-customer-group price override rules with validity date range and active/inactive flag.

---

## Running Tests

```bash
composer install

# Unit tests (no DB required)
vendor/bin/phpunit --testsuite Unit

# With HTML coverage report
vendor/bin/phpunit --testsuite Unit --coverage-html coverage/html/

# Integration tests (requires MySQL + Magento install)
vendor/bin/phpunit --testsuite Integration

# Code style (Magento2 standard)
vendor/bin/phpcs --standard=Magento2 src/

# Auto-fix
vendor/bin/php-cs-fixer fix src/
```

---

## Developer Helpers

```bash
source scripts/dev-commands.sh
m2_help              # list all commands
m2_cache_flush       # flush all Magento caches
m2_full_deploy       # maintenance → upgrade → compile → static → cache flush
m2_enable_dev_mode   # switch to developer mode
m2_log_module        # tail ecommerce_module.log
m2_db_backup         # dump DB to .sql.gz
```

---

## CI/CD Pipeline

| Job | Description |
|---|---|
| `code-quality` | PHPCS + PHPMD + PHP-CS-Fixer |
| `unit-tests` | PHPUnit on PHP 8.2 and 8.3 matrix |
| `integration-tests` | MySQL + OpenSearch services in GitHub Actions |
| `security-audit` | `composer audit` |
| `docker-build` | Build and push PHP image to GHCR (main/develop only) |

---

## Magento 2 Standards Applied

- PSR-4 autoloading · DI everywhere · Repository Pattern
- Plugin (Interceptor) with single responsibility
- `declare(strict_types=1)` on every file
- PHP 8.1+ readonly constructor promotion
- Accessible templates with full output escaping
- Schema.org microdata in product templates

---

## License

MIT
