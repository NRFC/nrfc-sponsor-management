<?php

declare(strict_types=1);

if ( ! class_exists( 'WP_Widget' ) ) {
	class WP_Widget {}
}

require_once dirname( __DIR__ ) . '/vendor/autoload.php';
require_once dirname( __DIR__ ) . '/src/NRFCSponsorManagement.class.php';
