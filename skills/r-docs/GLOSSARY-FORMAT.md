# GLOSSARY.md Format

```md
# {Context name}

{One or two sentences on what this context is.}

## Language

**Invoice**:
A request for payment for an **Order**, sent to its **Customer** after delivery.
_Avoid_: Bill, payment request

**Customer**:
A person or organization that places an **Order**.
_Avoid_: Client, buyer, account
```

- **Pick one word** per concept and list the others under `_Avoid_`.
- **One or two sentences.** Define what it is, not what it does.
- **Bold other glossary terms** inside a definition.
- **Only terms specific to this domain.** Not timeouts, retries or other programming terms.
- Group under subheadings when clusters appear.

## Several contexts

Most repos have one `GLOSSARY.md` at the root. A repo with several bounded contexts has a root `GLOSSARY-MAP.md` that lists each context's `GLOSSARY.md` and how the contexts relate:

```md
# Glossary Map

## Contexts

- [Ordering](./ordering/GLOSSARY.md): receives and tracks customer orders
- [Billing](./billing/GLOSSARY.md): generates invoices and takes payments

## Relationships

- **Ordering → Billing**: Ordering emits `OrderPlaced`; Billing creates the invoice
```

Infer which context the topic belongs to. If unclear, ask.
