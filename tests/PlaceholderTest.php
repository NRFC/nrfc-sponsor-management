<?php

declare(strict_types=1);

namespace new_plugin_name_placeholder\Tests;

use PHPUnit\Framework\TestCase;

final class PlaceholderTest extends TestCase {
	public function testPlaceholderClassIsLoadable(): void {
		self::assertTrue( class_exists( 'new_plugin_name_placeholder' ) );
	}
}