set hive.auto.convert.join=false;
with test_test_bs_collect as (select nvl(t2.`id`,t1.`id`) `id`,nvl(t2.`user_id`,t1.`user_id`) `user_id`,nvl(t2.`collet_type`,t1.`collet_type`) `collet_type`,
  nvl(t2.`collect_source`,t1.`collect_source`) `collect_source`,nvl(t2.`source_id`,t1.`source_id`) `source_id`,nvl(t2.`create_by`,t1.`create_by`) `create_by`,
  nvl(t2.`create_time`,t1.`create_time`) `create_time`,nvl(t2.`update_by`,t1.`update_by`) `update_by`,nvl(t2.`update_time`,t1.`update_time`) `update_time`,nvl(t2.`remark`,t1.`remark`) `remark`,
  nvl(t2.`is_reservation`,t1.`is_reservation`) `is_reservation`,nvl(t2.`need_red_point`,t1.`need_red_point`) `need_red_point`
  from ods.ods_bs_collect t1 full outer join
  ( select `id`,`user_id`,`collet_type`,`collect_source`,`source_id`,`create_by`,`create_time`,`update_by`,`update_time`,`remark`,`is_reservation`,need_red_point
    from ods.ods_bs_collect_d where dt = '${date_var}' ) t2
      on t1.id = t2.id)
insert overwrite table ods.ods_bs_collect select `id`,`user_id`,`collet_type`,`collect_source`,`source_id`,`create_by`,`create_time`,`update_by`,`update_time`,`remark`,`is_reservation`,need_red_point
  from test_test_bs_collect;
