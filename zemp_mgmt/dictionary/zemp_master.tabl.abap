@EndUserText.label : 'Employee Master Table'
@AbapCatalog.enhancement.category : #EXTENSIBLE_CHARACTER_NUMERIC
@AbapCatalog.tableCategory : #TRANSPARENT
@AbapCatalog.deliveryClass : #A
@AbapCatalog.dataMaintenance : #ALLOWED
define table zemp_master {
  key mandt   : mandt not null;
  key emp_id  : zde_emp_id not null;
  first_name  : zde_firstname;
  last_name   : zde_lastname;
  @AbapCatalog.foreignKey.label : 'Department FK'
  @AbapCatalog.foreignKey.keyType : #NON_KEY
  @AbapCatalog.foreignKey.screenCheck : true
  dept_id     : zde_dept_id
    with foreign key [0..*,1] zemp_dept
      where mandt = zemp_master.mandt
        and dept_id = zemp_master.dept_id;
  dob         : zde_dob;
  date_joined : zde_date_joined;
  status      : zde_status;
  created_by  : syuname;
  created_on  : sytatum;
}
