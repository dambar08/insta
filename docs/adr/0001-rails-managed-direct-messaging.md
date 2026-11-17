# Keep direct messaging in Rails

The product keeps one-to-one messaging in the Rails application and accepts server-readable message content, protected in transit and at rest, rather than introducing a separate Matrix service for end-to-end encryption. This preserves the Rails-owned REST/API and modular-monolith boundary, at the cost of server-side message confidentiality; staff access is therefore limited to reported excerpts or documented lawful/safety escalations and must be audited.
