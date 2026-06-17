set hive.auto.convert.join=false;
with test_test_bs_user_bind as (
select nvl(t2.`id`,t1.`id`) `id`,nvl(t2.`type`,t1.`type`) `type`,nvl(t2.`firebase_appid`,t1.`firebase_appid`) `firebase_appid`,nvl(t2.`from_id`,t1.`from_id`) `from_id`,
       nvl(t2.`to_id`,t1.`to_id`) `to_id`,nvl(t2.`provider`,t1.`provider`) `provider`,nvl(t2.`provider_id`,t1.`provider_id`) `provider_id`,
       nvl(t2.`create_time`,t1.`create_time`) `create_time`,nvl(t2.`update_time`,t1.`update_time`) `update_time`
from ods.ods_bs_user_bind t1 full outer join
    ( select `id`,`type`,`firebase_appid`,`from_id`,`to_id`,`provider`,`provider_id`,`create_time`,`update_time`
      from ods.ods_bs_user_bind_d where dt = '${date_var}' ) t2 on t1.id = t2.id)
insert overwrite table ods.ods_bs_user_bind
select `id`,`type`,`firebase_appid`,`from_id`,`to_id`,`provider`,`provider_id`,`create_time`,`update_time`
from test_test_bs_user_bind;
