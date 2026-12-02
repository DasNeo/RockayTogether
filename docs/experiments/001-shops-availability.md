# Gas station selection in the stock Missions catalog

- Date / scope: 2026-11-27, Steam 25106786. Cooked tables read locally in
  Python. The maintainer reported that Shops selects a job at random and the
  Gas Station cannot be selected directly in Missions.
- Status: **Shops contains the gas station scenario and yielded the expected
  quickplay ID** in [001-N5](001-gas-station-lobby-results.md).
- Initial attempt: the maintainer reported no separate gas station listing.
  The preserved startup-only copy `.local/evidence/001-gas-station-preflight-2026-11-27-UE4SS.log`
  records .17 BOOT and zero F8 batches in 23,278 bytes. SHA256
  `4C033F48B0E4673F83AAA21928332BD02798223113D2BFB93B159001BAD325DA`.
  Startup evidence supplies no selected lobby ID.

`DT_MultiplayerCommonJobsDatabase` has a `SmallHits` category. Its
`CategoryItemsDataTable` import resolves to `DT_qp_JobCategory_SmallHits`.
The category title and Shops tile resolve through `ST_qp_JobCategories` to
the English text **Small Jobs** and **Shops**. `SmallHits.Shops.MissionScenarios`
lists four exact scenario tags. The stock quickplay aggregate contains six
definition rows for those tags:

| Shops scenario | Quickplay definition rows | Campaign candidates with the same FPS class and scenario per row |
|---|---|---:|
| `Cheap_GasStation` | Downtown Center | 1 |
| `Cheap_CarDealer` | Downtown Center | 1 |
| `Robbery` | Downtown Center, Downtown Canal | 7 |
| `Multistore` | Downtown Center, Downtown Canal | 7 |

The gas station and jewelry quickplay rows both serialize `UnlockRespect=Low`
and `UnlockTag=None`, `EntitlementTag=None`. These properties do not establish
the active selection rules. The SDK also declares a scenario-based random
definition lookup. The maintainer's UI observation establishes random
selection at the Shops tile. No specific selector call or weighting was traced.
The original update grouped the gas station with early-respect scenarios.
[Ingame Studios Update 3](https://visitrockaycity.com/update-3-0-is-out-now/).

Reproduce the offline read with the scratch reader in the
[stock mission review](001-mission-table-source-review.md). The single Shops
capture yielded Gas Station and joined to the preserved campaign ID. Other
variants have their own stock candidates. [001-N5 results](001-gas-station-lobby-results.md).
