# WordPress plugin template

This template provides a starting point for WordPress plugins and includes Playwright for end-to-end tests.

Run `bash install.sh` from the project directory and enter a plugin name and vendor when prompted. The installer sanitizes those values for use in identifiers and replaces `new-plugin-name-placeholder` and `vendor-placeholder` in the template files. It also renames the plugin and class files, then installs available Composer and JavaScript dependencies.

The hyphenated placeholder is used in filenames and plugin metadata; PHP identifiers use `new_plugin_name_placeholder` so the template remains syntactically valid before initialization. Install development dependencies with `composer install` (including PHPUnit 11 and Brain Monkey for WordPress function mocks), then run `composer test`. Unit tests use a test-only `WP_Widget` stand-in and do not require a WordPress installation. The README is left unchanged by the installer.
