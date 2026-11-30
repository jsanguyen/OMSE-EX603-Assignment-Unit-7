# Schema Recommendation: Adding Region

**Choice: Hybrid**

I would add a small regions table (code, display name, parent region) and also copy a short region_code onto every play. Write volume barely goes up bc its just a couple extra bytes per play and we already know the region when the play gets logged.

The report can filter plays by region and only join to songs and regions since those tables are small and it doesnt have to join through all the listeners. It does need one more index on plays on (region_code, played_at) with track_id included which is about 115 MB and makes inserts a little slower but I think thats fine for a card a lot of people will use. I picked this because of Report A where the plain index still read about 10,000 heap blocks and it only got fast once the filter column was first in the index and the index had every column the query needed. If region was only on listeners it couldnt be first in a plays index and the report would have to scan a whole year of plays like Report B.
