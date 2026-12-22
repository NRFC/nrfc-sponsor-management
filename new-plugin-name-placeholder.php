<?php

/**
 * Plugin Name: new-plugin-name-placeholder
 * Description: new-plugin-name-placeholder
 * Version: 1.0.2
 * Author: Toby Batch <tech@nfn.org.uk>
 * License: MIT
 */

if ( ! defined( 'ABSPATH' ) ) {
	exit;
}

require_once __DIR__ . '/src/new-plugin-name-placeholder.class.php';

/**
 * Settings Page
 */
add_action(
	'admin_menu',
	function () {
		add_options_page(
			'new-plugin-name-placeholder Settings',
			'new-plugin-name-placeholder',
			'manage_options',
			'new-plugin-name-placeholder',
			'new_plugin_name_placeholder_render_settings_page'
		);
	}
);

/**
 * Register Settings
 */
add_action(
	'admin_init',
	function () {
		register_setting( 'new-plugin-name-placeholder_group', 'new-plugin-name-placeholder_settings' );
	}
);

/**
 * Render Settings Page
 */
function new_plugin_name_placeholder_render_settings_page() {
	$settings = get_option( 'new-plugin-name-placeholder_settings', array() );

        ?>
	<div class="wrap">
		<h1>new-plugin-name-placeholder Settings</h1>
	</div>
	<?php
}
