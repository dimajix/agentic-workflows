# Patterns

An example of a `dev/PATTERNS.md`, shortened from that of a project which keeps documents for its
users and runs agents on them. The setup skill reads it to show the form; it is not copied into a
project. Its links point to documents of that project.

The patterns the project is built by, one rule each, with what it rules out and where it is
described. A plan names the entry each new piece follows. A piece that follows none is an
architecture question, and the pattern decided becomes its entry here.

## Where to start

| To ... | use |
|---|---|
| keep a new kind of document | [One writer](#one-writer), [One holder per fact](#one-holder-per-fact) |
| bring a stopped object in line with what changed | [Reconciled as it starts](#reconciled-as-it-starts) |
| check a permission | [Who acts enforces](#who-acts-enforces) |
| share code over kinds, hold a service, replace a flag, test | [WORKFLOW.md](agent-workflows/WORKFLOW.md#design-principles), [CODING.md](agent-workflows/CODING.md) |

## Layers

Each layer uses what its row names, through what that offers.

| Layer | uses | never |
|---|---|---|
| **Frontends** (REST server, terminal) | views to read, procedures to change what spans objects, a controller for one act | a store, a policy |
| **Views** | the stores they reach, asking at every edge in the viewer's name | anything that acts |
| **Procedures** | controllers and the objects they find; stores to read | another procedure |
| **Controllers** | stores, the event bus, the policies, held | a view as a parameter |
| **Stores** | backends, the policies | |

## Documents and state

### One writer

Every document and kind of state has one writer, which stores a change first and announces it after.
It writes on the revision it read; refused as outdated, it reads again and applies its change once
more.
**Not:** a second place that changes it; announcing before storing.
[ARCHITECTURE.md](ARCHITECTURE.md#state-and-persistence)

### One holder per fact

Every fact has one holder; everything else reads it or derives a projection where it is read.
**Not:** a copy kept in step by hand.
[ARCHITECTURE.md](ARCHITECTURE.md#state-and-persistence)

### Records are not recomputed

Digests, the recipients of an entry of a history and what a newcomer was given are fixed when they
arise, and stored.
**Not:** deriving them anew when read.
[ARCHITECTURE.md](ARCHITECTURE.md#state-and-persistence)

## Running objects

### Reconciled as it starts

What changes while an object does not run is stored. As it starts, it brings what it derives in line
by one function, as though the change had happened while it ran.
**Not:** starting an object to change it; queuing the act.
[ARCHITECTURE.md](ARCHITECTURE.md#how-it-works)

## Permissions

### Who acts enforces

What an object does it enforces in the method that does it, and what spans objects the procedure
enforces. The store asks on every read and write. Whoever enforces asks the one place that decides.
**Not:** a frontend asking the policy; a check at the caller.
[SECURITY.md](SECURITY.md#where-permission-checks-go)

### Offering is not permitting

Views, flags, filters and lists of commands ask whether to show something; the act asks again
whether it is permitted.
**Not:** an act relying on having been offered.
[SECURITY.md](SECURITY.md#where-permission-checks-go)

### Refusals do not reveal

What the caller may not see is answered exactly like what does not exist.
**Not:** an answer or the text of an error that tells the two apart.
[SECURITY.md](SECURITY.md)

## Code

### The machinery asks, the kind answers

Generic code asks what it needs of a kind it does not know through a trait of its own, answered by
the kind or its owner. The trait asks for a fact; the decision stays the rule of the machinery.
**Not:** the machinery naming a kind, or being handed the kind's store to find the answer itself.
[WORKFLOW.md](agent-workflows/WORKFLOW.md#design-principles)
