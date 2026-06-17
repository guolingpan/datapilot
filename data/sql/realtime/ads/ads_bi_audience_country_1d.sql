


INSERT overwrite ads.ads_bi_audience_country_1d PARTITION(dt = '${date_var}')


with temp as (
  SELECT
      get_json_object(a.event_extra,'$.countryCode') country_code,
      get_json_object(a.event_extra,'$.language')    language,
      b.platform,
      a.audience_id,
      bitmap_agg(a.user_id)
    FROM dwd.dwd_flow_app_audiences_event_view AS a
    LEFT JOIN dim.dim_user_account_view        AS b  ON a.user_id = b.user_id
  WHERE  a.dt  =  '${date_var}'
    AND a.audience_id > 0
    GROUP BY 1,2,3,4
)
select 
'${date_var}',
md5(concat_ws('-',country_code,language,platform,audience_id)) md5_key,
*
from temp;