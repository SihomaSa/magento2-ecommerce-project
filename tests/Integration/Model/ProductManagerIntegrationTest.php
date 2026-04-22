<?php
declare(strict_types=1);

namespace Vendor\EcommerceModule\Test\Integration\Model;

use Magento\TestFramework\Helper\Bootstrap;
use Magento\TestFramework\ObjectManager;
use PHPUnit\Framework\TestCase;
use Vendor\EcommerceModule\Model\ProductManager;
use Magento\Catalog\Api\ProductRepositoryInterface;
use Magento\Catalog\Api\Data\ProductInterfaceFactory;
use Magento\Catalog\Model\Product\Type;

/**
 * Integration tests for ProductManager
 *
 * Requires a Magento 2 test environment:
 *   vendor/bin/phpunit --testsuite Integration \
 *       -c dev/tests/integration/phpunit.xml.dist
 *
 * @covers \Vendor\EcommerceModule\Model\ProductManager
 * @magentoAppIsolation enabled
 * @magentoDbIsolation  enabled
 */
class ProductManagerIntegrationTest extends TestCase
{
    private ObjectManager       $objectManager;
    private ProductManager      $productManager;
    private ProductRepositoryInterface $productRepository;
    private ProductInterfaceFactory    $productFactory;

    protected function setUp(): void
    {
        $this->objectManager     = Bootstrap::getObjectManager();
        $this->productManager    = $this->objectManager->get(ProductManager::class);
        $this->productRepository = $this->objectManager->get(ProductRepositoryInterface::class);
        $this->productFactory    = $this->objectManager->get(ProductInterfaceFactory::class);
    }

    /**
     * @magentoDataFixture Magento/Catalog/_files/products_with_layered_navigation_attribute.php
     */
    public function testGetProductsByCategoryReturnsResults(): void
    {
        $products = $this->productManager->getProductsByCategory(2); // Default root category
        $this->assertIsArray($products);
    }

    /**
     * @magentoDataFixture Magento/Catalog/_files/product_simple.php
     */
    public function testUpdateProductPriceUpdatesCorrectly(): void
    {
        $sku     = 'simple';
        $product = $this->productRepository->get($sku);
        $id      = (int) $product->getId();

        $result = $this->productManager->updateProductPrice($id, 99.95);
        $this->assertTrue($result);

        // Re-load from DB to verify persistence
        $updated = $this->productRepository->get($sku, false, null, true);
        $this->assertEquals(99.95, (float) $updated->getPrice(), '', 0.001);
    }

    public function testUpdateProductPriceReturnsFalseForInvalidId(): void
    {
        $result = $this->productManager->updateProductPrice(0, 10.00);
        $this->assertFalse($result);
    }

    /**
     * @magentoDataFixture Magento/Catalog/_files/product_simple.php
     */
    public function testGetBySkuReturnsCorrectProduct(): void
    {
        $product = $this->productManager->getBySku('simple');
        $this->assertNotNull($product);
        $this->assertEquals('simple', $product->getSku());
    }

    public function testGetBySkuReturnsNullForMissingSku(): void
    {
        $product = $this->productManager->getBySku('sku-that-does-not-exist-xyz');
        $this->assertNull($product);
    }
}
