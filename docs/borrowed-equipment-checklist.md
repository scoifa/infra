# Check a borrowed lab computer

Use the [community intake policy](https://github.com/scoifa/.github/blob/main/docs/hardware.md)
for custody, approval and sanitization. Record condition and evidence in the
private inventory. Public summaries can describe the workload, result and
next decision without names, serial numbers or locations.

## Before taking custody

| Check | Pass | Hold or refer |
| --- | --- | --- |
| Authority and return | The owner confirms permitted use, accessories, return date and responsible custodian. | Hold if a release or loan record is pending. Refer to the owner if the scope is unclear. |
| Condition and accessories | The enclosure, ventilation, power supply and required console accessories are present and visibly sound. | Refer visible damage or a questionable supply to the owner. |
| Storage | Storage is removed or the owner supplies a verified sanitization record for the included device. | Hold powered off if the contents or custody are unclear. Ask the owner to resolve storage handling. |
| Intended workload | A maintainer can name the task, expected resources and the threshold the machine must meet. | Hold until there is a workload and an operator. |

## After authorization

| Check | Pass | Hold or refer |
| --- | --- | --- |
| Console and boot | Boot an approved image, reach the local console and shut down cleanly. | Hold if output is unavailable or boot repeatedly fails. Refer defects to the owner. |
| Read-only health | Record capacity and available health indicators from approved storage. Check that memory and storage match the offer. | Hold on missing evidence or inconsistent capacity. Refer storage warnings to the owner. |
| Representative workload | Run the agreed task and record elapsed time, peak resource use and observed errors. | Hold if it misses the agreed threshold or shows instability. |
| Return readiness | Confirm accessories, the return date and owner instructions for handling test data. Restore the agreed return state. | Refer any damage or unclear data handling to the owner before returning the unit. |

Accept the unit into service when the applicable checks pass and the
custodian records the approved result. Keep a held unit outside the
active workload while the owner or custodian resolves the missing check.
Any physical disk work follows the existing approval process.

## Synthetic example

A fictional desktop offer includes a power supply and monitor. It would
serve one local VM, and the owner reports an SSD with unknown contents.
The condition and workload are plausible. Storage remains unresolved and
the boot checks have yet to be authorized. **Decision: hold powered off and
refer storage handling to the owner.** Recheck only after the owner provides
the accepted storage evidence and records the permitted tests.

For a replacement that has passed intake, use the
[host replacement procedure](operations.md#replace-a-host).
