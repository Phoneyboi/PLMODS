-- Every revision of one item, newest first.
SELECT d.revision, d.state, d.state_category, a.name AS released_by, d.released_at,
       d.is_latest_released, d.is_latest
FROM plm.revision_detail d
LEFT JOIN plm.actor a ON a.id = d.released_by
WHERE d.number = %(number)s
ORDER BY d.revision_sequence DESC;
