<?php
declare(strict_types=1);

namespace Vendor\EcommerceModule\Test\Unit\Model;

use PHPUnit\Framework\TestCase;
use PHPUnit\Framework\MockObject\MockObject;
use Vendor\EcommerceModule\Model\ProductManager;
use Magento\Catalog\Api\ProductRepositoryInterface;
use Magento\Catalog\Api\Data\ProductInterface;
use Magento\Framework\Api\SearchCriteriaBuilder;
use Magento\Framework\Api\FilterBuilder;
use Magento\Framework\Api\Filter;
use Magento\Framework\Api\SearchCriteria;
use Magento\Framework\Api\SearchResultsInterface;
use Magento\Framework\Exception\NoSuchEntityException;
use Psr\Log\LoggerInterface;

/**
 * Unit tests for ProductManager
 *
 * @covers \Vendor\EcommerceModule\Model\ProductManager
 */
class ProductManagerTest extends TestCase
{
    private ProductManager $sut;
    private MockObject     $productRepository;
    private MockObject     $searchCriteriaBuilder;
    private MockObject     $filterBuilder;
    private MockObject     $logger;

    protected function setUp(): void
    {
        $this->productRepository     = $this->createMock(ProductRepositoryInterface::class);
        $this->searchCriteriaBuilder = $this->createMock(SearchCriteriaBuilder::class);
        $this->filterBuilder         = $this->createMock(FilterBuilder::class);
        $this->logger                = $this->createMock(LoggerInterface::class);

        $this->sut = new ProductManager(
            $this->productRepository,
            $this->searchCriteriaBuilder,
            $this->filterBuilder,
            $this->logger
        );
    }

    // ── getProductsByCategory ─────────────────────────────

    public function testGetProductsByCategoryReturnsProductList(): void
    {
        $mockProduct = $this->createMock(ProductInterface::class);
        $mockResults = $this->createMock(SearchResultsInterface::class);
        $mockFilter  = $this->createMock(Filter::class);
        $mockCriteria= $this->createMock(SearchCriteria::class);

        $this->filterBuilder->method('setField')->willReturnSelf();
        $this->filterBuilder->method('setValue')->willReturnSelf();
        $this->filterBuilder->method('setConditionType')->willReturnSelf();
        $this->filterBuilder->method('create')->willReturn($mockFilter);

        $this->searchCriteriaBuilder->method('addFilters')->willReturnSelf();
        $this->searchCriteriaBuilder->method('setCurrentPage')->willReturnSelf();
        $this->searchCriteriaBuilder->method('setPageSize')->willReturnSelf();
        $this->searchCriteriaBuilder->method('create')->willReturn($mockCriteria);

        $mockResults->method('getItems')->willReturn([$mockProduct]);
        $this->productRepository->method('getList')->willReturn($mockResults);

        $result = $this->sut->getProductsByCategory(5);

        $this->assertIsArray($result);
        $this->assertCount(1, $result);
        $this->assertInstanceOf(ProductInterface::class, $result[0]);
    }

    public function testGetProductsByCategoryReturnsEmptyArrayOnException(): void
    {
        $this->filterBuilder->method('setField')->willReturnSelf();
        $this->filterBuilder->method('setValue')->willReturnSelf();
        $this->filterBuilder->method('setConditionType')->willReturnSelf();
        $this->filterBuilder->method('create')->willThrowException(new \RuntimeException('DB error'));

        $this->logger->expects($this->once())->method('error');

        $result = $this->sut->getProductsByCategory(5);
        $this->assertSame([], $result);
    }

    // ── updateProductPrice ────────────────────────────────

    public function testUpdateProductPriceReturnsFalseForNegativePrice(): void
    {
        $this->logger->expects($this->once())->method('warning');
        $this->assertFalse($this->sut->updateProductPrice(1, -5.0));
    }

    public function testUpdateProductPriceReturnsFalseForZeroPrice(): void
    {
        $this->logger->expects($this->once())->method('warning');
        $this->assertFalse($this->sut->updateProductPrice(1, 0.0));
    }

    public function testUpdateProductPriceReturnsFalseWhenProductNotFound(): void
    {
        $this->productRepository
            ->method('getById')
            ->willThrowException(new NoSuchEntityException(__('Not found')));

        $this->logger->expects($this->once())->method('error');
        $this->assertFalse($this->sut->updateProductPrice(999, 29.99));
    }

    public function testUpdateProductPriceReturnsTrueOnSuccess(): void
    {
        $product = $this->createMock(ProductInterface::class);
        $product->expects($this->once())->method('setPrice')->with(49.99);

        $this->productRepository->method('getById')->willReturn($product);
        $this->productRepository->expects($this->once())->method('save');
        $this->logger->expects($this->once())->method('info');

        $this->assertTrue($this->sut->updateProductPrice(1, 49.99));
    }

    // ── getBySku ──────────────────────────────────────────

    public function testGetBySkuReturnsProductOnSuccess(): void
    {
        $product = $this->createMock(ProductInterface::class);
        $this->productRepository->method('get')->with('TEST-SKU')->willReturn($product);

        $this->assertSame($product, $this->sut->getBySku('TEST-SKU'));
    }

    public function testGetBySkuReturnsNullForUnknownSku(): void
    {
        $this->productRepository
            ->method('get')
            ->willThrowException(new NoSuchEntityException(__('Not found')));

        $this->logger->expects($this->once())->method('warning');
        $this->assertNull($this->sut->getBySku('MISSING-SKU'));
    }
}
