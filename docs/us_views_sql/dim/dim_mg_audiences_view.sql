CREATE VIEW `dim`.`dim_mg_audiences_view`
(
  `id` COMMENT "受众id（主键id）",
  `audiences_name` COMMENT "受众名称",
  `audiences_specification` COMMENT "受众特征,它是一个list的json串，对应的属性有：audiencesCondition:条件，audiencesLogicalSymbol:逻辑符号，audiencesContent:值内容，audiencesUnit:单位;商业行为用户:0-既不是广告用户，也不是付费用户，1-广告用户，2-付费用户，3-混合用户;设备类型:0-全选,1-安卓,2-ios",
  `real_time_flag` COMMENT "实时标识，1-非实时，2-实时",
  `estimate_person_num` COMMENT "预估人数",
  `rfm_flag` COMMENT "rfm受众规则标识，0-否，1-是",
  `create_time` COMMENT "创建时间",
  `update_time` COMMENT "更新时间",
  `create_by` COMMENT "新增者",
  `update_by` COMMENT "更新者",
  `del_flag` COMMENT "删除标志 0-未删除 1-已删除"
) AS
SELECT `ods`.`ods_mg_audiences`.`id`, `ods`.`ods_mg_audiences`.`audiences_name`, `ods`.`ods_mg_audiences`.`audiences_specification`, `ods`.`ods_mg_audiences`.`real_time_flag`, `ods`.`ods_mg_audiences`.`estimate_person_num`, `ods`.`ods_mg_audiences`.`rfm_flag`, `ods`.`ods_mg_audiences`.`create_time`, `ods`.`ods_mg_audiences`.`update_time`, `ods`.`ods_mg_audiences`.`create_by`, `ods`.`ods_mg_audiences`.`update_by`, `ods`.`ods_mg_audiences`.`del_flag`
FROM `ods`.`ods_mg_audiences`;
