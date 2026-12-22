<?php

declare(strict_types=1);

namespace nrfc_sponsor_management\Tests\NRFCSponsorManagement\Tests;

use Closure;
use Brain\Monkey;
use Brain\Monkey\Functions;
use NRFCSponsorManagement\NRFCSponsorManagement;
use NRFCSponsorManagement\SponsorTypeWidget;
use ReflectionClass;
use PHPUnit\Framework\TestCase;

final class NRFCSponsorManagementCoreTest extends TestCase {

	private NRFCSponsorManagement $sponsor_management;
	private SponsorTypeWidget $widget;
	private array $original_post;

	protected function setUp(): void {
		parent::setUp();
		Monkey\setUp();

		$this->original_post = $_POST;
		$_POST = array();

		$sponsor_management_reflection = new ReflectionClass( NRFCSponsorManagement::class );
		$this->sponsor_management      = $sponsor_management_reflection->newInstanceWithoutConstructor();

		$widget_reflection = new ReflectionClass( SponsorTypeWidget::class );
		$this->widget      = $widget_reflection->newInstanceWithoutConstructor();
	}

	protected function tearDown(): void {
		try {
			Monkey\tearDown();
		} finally {
			$_POST = $this->original_post;
			parent::tearDown();
		}
	}

	public function test_add_admin_columns_inserts_type_and_url_after_title(): void {
		$columns = array(
			'cb'    => '<input type="checkbox" />',
			'title' => 'Title',
			'date'  => 'Date',
		);

		$result = $this->sponsor_management->addAdminColumns( $columns );

		self::assertSame( array( 'cb', 'title', 'sponsor_type', 'sponsor_url', 'date' ), array_keys( $result ) );
		self::assertSame( 'Type', $result['sponsor_type'] );
		self::assertSame( 'URL', $result['sponsor_url'] );
	}

	public function test_widget_update_sanitizes_and_validates_settings(): void {
		Functions\expect( 'sanitize_text_field' )
			->twice()
			->andReturnUsing( static fn ( string $value ): string => trim( strip_tags( $value ) ) );

		$new_instance = array(
			'title'       => '  <b>Main Sponsors</b>  ',
			'type'        => 'invalid-type',
			'show_titles' => '1',
			'columns'     => '9',
		);

		$result = $this->widget->update( $new_instance, array() );

		self::assertSame( 'Main Sponsors', $result['title'] );
		self::assertSame( '', $result['type'] );
		self::assertSame( 1, $result['show_titles'] );
		self::assertSame( 6, $result['columns'] );
	}

	public function test_detect_delimiter_selects_expected_separator(): void {
		$detect_delimiter = Closure::bind(
			fn ( string $line ): string => $this->detectDelimiter( $line ),
			$this->sponsor_management,
			NRFCSponsorManagement::class
		);

		self::assertIsCallable( $detect_delimiter );
		self::assertSame( ',', $detect_delimiter( "name,url,type\n" ) );
		self::assertSame( ';', $detect_delimiter( "name;url;type\n" ) );
		self::assertSame( "\t", $detect_delimiter( "name\turl\ttype\n" ) );
	}

	public function test_save_sponsor_meta_returns_early_when_nonce_invalid(): void {
		$nonce_was_checked = false;
		Functions\expect( 'wp_verify_nonce' )
			->once()
			->with( 'invalid', 'save_sponsor_details' )
			->andReturnUsing(
				static function ( string $nonce, string $action ) use ( &$nonce_was_checked ): bool {
					$nonce_was_checked = $nonce === 'invalid' && $action === 'save_sponsor_details';
					return false;
				}
			);
		Functions\expect( 'current_user_can' )->never();
		Functions\expect( 'esc_url_raw' )->never();
		Functions\expect( 'sanitize_text_field' )->never();
		Functions\expect( 'update_post_meta' )->never();

		$_POST = array(
			'sponsor_details_nonce' => 'invalid',
			'sponsor_url'           => 'https://example.com',
			'sponsor_type'          => 'gold',
		);

		$this->sponsor_management->saveSponsorMeta( 42 );

		self::assertTrue( $nonce_was_checked );
	}

	public function test_save_sponsor_meta_updates_url_and_type_when_valid(): void {
		Functions\expect( 'wp_verify_nonce' )
			->once()
			->with( 'valid', 'save_sponsor_details' )
			->andReturn( true );
		Functions\expect( 'current_user_can' )
			->once()
			->with( 'edit_post', 77 )
			->andReturn( true );
		Functions\expect( 'esc_url_raw' )
			->once()
			->with( ' https://example.com/sponsor ' )
			->andReturn( 'https://example.com/sponsor' );
		Functions\expect( 'sanitize_text_field' )
			->once()
			->with( ' silver ' )
			->andReturn( 'silver' );
		$updated_meta = array();
		Functions\expect( 'update_post_meta' )
			->twice()
			->andReturnUsing(
				static function ( int $post_id, string $meta_key, string $meta_value ) use ( &$updated_meta ): bool {
					$updated_meta[] = array(
						'post_id'    => $post_id,
						'meta_key'   => $meta_key,
						'meta_value' => $meta_value,
					);
					return true;
				}
			);

		$_POST = array(
			'sponsor_details_nonce' => 'valid',
			'sponsor_url'           => ' https://example.com/sponsor ',
			'sponsor_type'          => ' silver ',
		);

		$this->sponsor_management->saveSponsorMeta( 77 );

		self::assertCount( 2, $updated_meta );
		self::assertSame( array( 77, 77 ), array_column( $updated_meta, 'post_id' ) );
		self::assertSame( array( '_sponsor_url', '_sponsor_type' ), array_column( $updated_meta, 'meta_key' ) );
		self::assertSame( array( 'https://example.com/sponsor', 'silver' ), array_column( $updated_meta, 'meta_value' ) );
	}
}
