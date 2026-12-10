# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

### Added
- Sports Tournaments theme (`APP_NAME=Sports Tournaments`, `APP_OWNER=S23070505`) and `/api/tournaments` endpoint aliases.
- `PASSWORD_REQUIRE_SYMBOL` configuration flag and variant password policy enforcement (min length 12, symbol required).
- Extended `.gitignore` for Terraform plans, kubeconfigs, AWS CLI configs, and log files.
