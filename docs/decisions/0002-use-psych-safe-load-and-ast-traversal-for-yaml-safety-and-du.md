# Use Psych safe_load and AST traversal for YAML safety and duplicate detection

Status: accepted (generated, pending human review)

## Context

The YAML locale files are untrusted input; a malicious file could execute Ruby code or cause unexpected behavior. Standard YAML.load is unsafe. Also, duplicate keys silently overwrite values and could hide translation errors.

## Decision

Parse YAML with Psych's AST to detect duplicate keys with line numbers, then use YAML.safe_load with permitted_classes: [] and aliases: false to obtain a safe Ruby hash.

## Consequences

The library is safe against object injection and duplicate keys are always reported with precise locations. Slight performance overhead from parsing twice (AST + safe_load), acceptable for typical locale file sizes.
