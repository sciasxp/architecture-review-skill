# Lens: domain (Domain-Driven Design)

Finds where the code's model and language drift from the domain, and where foreign models leak in.

## Signals

- **Language drift**: glossary says "Chapter", code says `Episode`, UI says "Part". Types named after mechanics (`DataManager`, `Helper`, `Handler`) where a domain word exists.
- **One model, several meanings**: a single type carrying fields that only make sense in different contexts (reading progress, billing, sync state on one persisted entity). Candidate bounded contexts.
- **Persistence models as the domain**: domain rules written against ORM entities or network DTOs, so rules cannot run without the database or parser, cross threads safely, or be tested without them. A plain immutable value type for the rule's input is often the fix (the profile's *Lens hooks* name the stack's types).
- **Missing anti-corruption adapter**: a foreign model (an HTTP JSON, a scraped HTML page, a third-party SDK type, an AI engine response) travels past the first module that receives it.
- **Invariants spread out**: a rule that must hold across several objects is enforced in several places, or nowhere (an aggregate is missing).

## Probes

The profile's *Lens hooks* for domain show where persistence and DTO types reach. Then list type names and compare them against the glossary by eye:

```bash
grep -rnoE '(struct|class|enum|actor|protocol|interface|object|record) [A-Z][A-Za-z0-9]*' "${INC[@]}" . | grep -vE "^[^:]*$SKIP" | awk '{print $NF}' | sort -u
```

## Scale caveat

Small, CRUD-shaped apps keep their persisted entities as the model; the persistence framework is the domain there and that is fine. Flag persistence-in-domain only where real rules exist (calculations, state machines, invariants) and a test or second consumer (extension, second platform, background worker) is blocked by it. Aggregates only where an invariant spans objects.

## Candidate shape

"Introduce bounded context X with its own model; translate at the seam with an anti-corruption adapter." Or: "Move rule R onto an immutable value type; the persisted entity maps to it at the persistence seam." Name the glossary terms added.
