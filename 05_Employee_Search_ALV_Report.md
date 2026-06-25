# SAP ABAP Project: Employee Management System (EMS)
## Phase 5: Employee Search & Reporting Module (ALV)

**Program Name:** `ZEMP_SEARCH_ALV_REPORT`  
**Transaction Code:** `ZEMP_SEARCH`  
**Target Release:** SAP NetWeaver 7.5 / SAP S/4HANA  
**Author:** Senior SAP ABAP Consultant  

---

## 1. Module Overview & Technical Architecture

The **Employee Search & Reporting Module** (`ZEMP_SEARCH_ALV_REPORT`) provides an advanced analytics and searching dashboard for HR Administrators and Financial Officers. It enables multi-criteria filtering and delivers a highly polished, interactive ALV grid displaying consolidated employee master data, department descriptions, and net salary figures.

```
+-----------------------------------------------------------------------+
|                    SELECTION SCREEN (Screen 1000)                     |
|    [ Employee ID:    10000001     to    10000005                 ]    |
|    [ Department ID:  IT01         to    HR01                     ]    |
|    [ Date Joined:                 to                             ]    |
|    [ Status:         A            to                             ]    |
+-----------------------------------------------------------------------+
                                    |
        START-OF-SELECTION: Call LCL_EMPLOYEE_SEARCH->GET_DATA( )
                                    v
+-----------------------------------------------------------------------+
|                 S/4HANA CODE-TO-DATA PUSHDOWN JOIN                    |
|    (ZEMP_MASTER <INNER JOIN> ZEMP_DEPT <LEFT JOIN> ZEMP_SALARY)       |
+-----------------------------------------------------------------------+
                                    |
                      Pass data to CL_SALV_TABLE
                                    v
+-----------------------------------------------------------------------+
|                        OO ALV GRID DISPLAY                            |
|    [Toolbar: Sort | Filter | Export to Excel | Layout Settings]     |
|    [Zebra Striping | Auto-Optimized Columns | Currency Link]          |
+-----------------------------------------------------------------------+
```

### Advanced Enterprise Features Implemented:
1. **S/4HANA Code-to-Data Paradigm:** Utilizes a highly optimized 3-table Open SQL join (`ZEMP_MASTER`, `ZEMP_DEPT`, `ZEMP_SALARY`). This eliminates legacy `SELECT` within `SELECT` loops or memory-heavy `FOR ALL ENTRIES` statements, pushing data aggregation directly to the SAP HANA database layer.
2. **Object-Oriented ALV (`CL_SALV_TABLE`):** Completely replaces legacy procedural ALV (`REUSE_ALV_GRID_DISPLAY`). Provides native support for ALV functions, column optimization, and zebra striping.
3. **Dynamic Currency Referencing:** Uses `CL_SALV_COLUMN_TABLE` to explicitly bind `CURR_CODE` as the currency reference for `NET_SALARY`, guaranteeing proper formatting across different international currencies.
4. **Class-Based Exception Handling:** Encapsulates ALV generation within `TRY...CATCH` blocks handling `CX_SALV_MSG` and `CX_SALV_NOT_FOUND`.

---

## 2. Complete ABAP Source Code (`ZEMP_SEARCH_ALV_REPORT`)

```abap
*&---------------------------------------------------------------------*
*& Report ZEMP_SEARCH_ALV_REPORT
*&---------------------------------------------------------------------*
*& Description: Multi-Criteria Employee Search & OO ALV Report
*& Package:     ZEMP_MGMT
*& T-Code:      ZEMP_SEARCH
*& Target:      SAP NetWeaver 7.5 / S/4HANA
*&---------------------------------------------------------------------*
REPORT zemp_search_alv_report MESSAGE-ID zemp_msg.

*----------------------------------------------------------------------*
*       TABLES DECLARATION (For Selection Screen Links)
*----------------------------------------------------------------------*
TABLES: zemp_master.

*----------------------------------------------------------------------*
*       CLASS lcl_employee_search DEFINITION
*----------------------------------------------------------------------*
CLASS lcl_employee_search DEFINITION FINAL.
  PUBLIC SECTION.
    " Type definition for selection table ranges
    TYPES: tt_empid  TYPE RANGE OF zemp_master-emp_id,
           tt_deptid TYPE RANGE OF zemp_master-dept_id,
           tt_date   TYPE RANGE OF zemp_master-date_joined,
           tt_stat   TYPE RANGE OF zemp_master-status.

    METHODS:
      get_data IMPORTING it_empid  TYPE tt_empid
                         it_deptid TYPE tt_deptid
                         it_date   TYPE tt_date
                         it_stat   TYPE tt_stat,
      display_alv.

  PRIVATE SECTION.
    " Internal table matching our DDIC ALV Structure ZEMP_S_ALV_EMP
    DATA: mt_alv_data TYPE TABLE OF zemp_s_alv_emp.
ENDCLASS.

*----------------------------------------------------------------------*
*       CLASS lcl_employee_search IMPLEMENTATION
*----------------------------------------------------------------------*
CLASS lcl_employee_search IMPLEMENTATION.

  METHOD get_data.
    " Modern Open SQL 3-Table Join adhering to S/4HANA pushdown principles
    SELECT m~emp_id,
           m~first_name,
           m~last_name,
           m~dept_id,
           d~dept_name,
           d~location,
           m~date_joined,
           m~status,
           s~curr_code,
           s~net_salary
      FROM zemp_master AS m
      INNER JOIN zemp_dept AS d
        ON m~dept_id = d~dept_id
      LEFT OUTER JOIN zemp_salary AS s
        ON m~emp_id = s~emp_id
      WHERE m~emp_id      IN @it_empid
        AND m~dept_id     IN @it_deptid
        AND m~date_joined IN @it_date
        AND m~status      IN @it_stat
      INTO TABLE @mt_alv_data.

    IF sy-subrc <> 0.
      " No employee records found matching selection.
      MESSAGE i010(zemp_msg).
    ENDIF.
  ENDMETHOD.

  METHOD display_alv.
    IF mt_alv_data IS INITIAL.
      RETURN.
    ENDIF.

    TRY.
        " Instantiate ALV table factory using inline declaration
        cl_salv_table=>factory(
          IMPORTING
            r_salv_table = DATA(lo_salv_table)
          CHANGING
            t_table      = mt_alv_data ).

        " 1. Enable standard ALV functions (Filter, Sort, Export to Excel)
        DATA(lo_functions) = lo_salv_table->get_functions( ).
        lo_functions->set_all( abap_true ).

        " 2. Configure display settings (Zebra striping & Report Header)
        DATA(lo_display) = lo_salv_table->get_display_settings( ).
        lo_display->set_striped_pattern( abap_true ).
        lo_display->set_list_header( 'Employee Search & Consolidated Report' ).

        " 3. Optimize column widths
        DATA(lo_columns) = lo_salv_table->get_columns( ).
        lo_columns->set_optimize( abap_true ).

        " 4. Configure specific column attributes (Currency binding for Net Salary)
        DATA(lo_column) = CAST cl_salv_column_table( lo_columns->get_column( 'NET_SALARY' ) ).
        lo_column->set_currency_column( 'CURR_CODE' ).

        " Display the fully configured ALV Grid
        lo_salv_table->display( ).

      CATCH cx_salv_msg INTO DATA(lx_salv_msg).
        MESSAGE lx_salv_msg->get_text( ) TYPE 'E'.
      CATCH cx_salv_not_found INTO DATA(lx_not_found).
        MESSAGE lx_not_found->get_text( ) TYPE 'E'.
    ENDTRY.
  ENDMETHOD.

ENDCLASS.

*----------------------------------------------------------------------*
*       SELECTION-SCREEN DEFINITION
*----------------------------------------------------------------------*
SELECTION-SCREEN BEGIN OF BLOCK b1 WITH FRAME TITLE TEXT-001.
  SELECT-OPTIONS: s_empid  FOR zemp_master-emp_id,
                  s_deptid FOR zemp_master-dept_id,
                  s_date   FOR zemp_master-date_joined,
                  s_stat   FOR zemp_master-status.
SELECTION-SCREEN END OF BLOCK b1.

*----------------------------------------------------------------------*
*       INITIALIZATION
*----------------------------------------------------------------------*
INITIALIZATION.
  " Default status to Active ('A') upon initial load
  s_stat-sign   = 'I'.
  s_stat-option = 'EQ'.
  s_stat-low    = 'A'.
  APPEND s_stat TO s_stat.

*----------------------------------------------------------------------*
*       START-OF-SELECTION
*----------------------------------------------------------------------*
START-OF-SELECTION.
  " Instantiate local search manager class
  DATA(lo_search_manager) = NEW lcl_employee_search( ).

  " Retrieve data from database based on selection screen ranges
  lo_search_manager->get_data( it_empid  = s_empid[]
                               it_deptid = s_deptid[]
                               it_date   = s_date[]
                               it_stat   = s_stat[] ).

  " Render ALV Grid
  lo_search_manager->display_alv( ).
```

---

## 3. Transaction Code Creation (`SE93`)

* **Transaction Code:** `ZEMP_SEARCH`
* **Transaction Type:** Program and selection screen (Report transaction)
* **Program:** `ZEMP_SEARCH_ALV_REPORT`
* **Selection Screen:** `1000` (Default selection screen generated by `REPORT`)
* **GUI Support:** SAP GUI for Windows, SAP GUI for HTML, SAP GUI for Java.

---

## 4. Line-by-Line Code Explanation

### Header & Tables Declaration
* `REPORT zemp_search_alv_report MESSAGE-ID zemp_msg.`: Declares the executable report name and establishes the binding to custom message class `ZEMP_MSG`.
* `TABLES: zemp_master.`: Declares `ZEMP_MASTER` as a global table structure in the program. This is mandatory so that `SELECT-OPTIONS` can reference its fields for UI element generation.

### Local Class Definition (`LCL_EMPLOYEE_SEARCH`)
* `CLASS lcl_employee_search DEFINITION FINAL.`: Declares a final local class to encapsulate data fetching and ALV rendering. Marking it `FINAL` improves runtime execution speed.
* `PUBLIC SECTION.`: Opens the public visibility block.
* `TYPES: tt_empid TYPE RANGE OF zemp_master-emp_id,...`: Defines local table types for selection ranges (`RANGE OF`). In ABAP, `SELECT-OPTIONS` generate internal range tables (`sign`, `option`, `low`, `high`). Defining these explicit types allows us to pass `SELECT-OPTIONS` cleanly into class methods.
* `METHODS: get_data IMPORTING ...`: Declares the data retrieval method with typed importing parameters corresponding to the range table types.
* `METHODS: display_alv.`: Declares the public method responsible for rendering the ALV grid.
* `PRIVATE SECTION.`: Opens the private visibility block for internal class state.
* `DATA: mt_alv_data TYPE TABLE OF zemp_s_alv_emp.`: Declares an internal table attribute (`mt_alv_data`) structured exactly like our DDIC ALV structure `ZEMP_S_ALV_EMP`.

### Class Implementation (`get_data`)
* `CLASS lcl_employee_search IMPLEMENTATION.`: Opens the implementation block for the class methods.
* `METHOD get_data.`: Implements data retrieval.
* `SELECT m~emp_id, m~first_name, m~last_name, m~dept_id, d~dept_name, d~location, m~date_joined, m~status, s~curr_code, s~net_salary`: Initiates an Open SQL query selecting specific fields across multiple tables, prefixing each field with its table alias (`m~`, `d~`, `s~`). Selecting explicit fields rather than `SELECT *` drastically cuts memory consumption.
* `FROM zemp_master AS m`: Defines `ZEMP_MASTER` as the primary base table with alias `m`.
* `INNER JOIN zemp_dept AS d ON m~dept_id = d~dept_id`: Performs an inner join with `ZEMP_DEPT` (`d`) matching the foreign key `DEPT_ID`. This filters out any employee with an invalid department and pulls in `DEPT_NAME` and `LOCATION`.
* `LEFT OUTER JOIN zemp_salary AS s ON m~emp_id = s~emp_id`: Performs a left outer join with `ZEMP_SALARY` (`s`) matching `EMP_ID`. A left outer join ensures that even if an employee's salary record hasn't been generated yet, their master record still appears in the search results (with null/zero salary fields).
* `WHERE m~emp_id IN @it_empid AND m~dept_id IN @it_deptid...`: Filters the query using the importing range tables. The `@` symbol escapes the local ABAP internal tables (`@it_empid`), adhering to modern NW 7.5 syntax rules. `IN` matches against the range tables.
* `INTO TABLE @mt_alv_data.`: Dumps the joined result directly into the class attribute table `mt_alv_data`.
* `IF sy-subrc <> 0. MESSAGE i010(zemp_msg). ENDIF.`: Checks if any records matched the criteria. If `sy-subrc <> 0` (no rows found), displays an Information message `010` ("No employee records found matching selection") in the status bar, allowing the user to adjust their selection parameters.

### Class Implementation (`display_alv`)
* `METHOD display_alv.`: Implements ALV rendering.
* `IF mt_alv_data IS INITIAL. RETURN. ENDIF.`: Acts as a guard clause. If `mt_alv_data` is empty (no records fetched), exits the method immediately to prevent rendering an empty ALV screen.
* `TRY.`: Opens a try block to catch class-based ALV exceptions.
* `cl_salv_table=>factory( IMPORTING r_salv_table = DATA(lo_salv_table) CHANGING t_table = mt_alv_data ).`: Calls the static `FACTORY` method of `CL_SALV_TABLE`. It automatically inspects the structure of `mt_alv_data` (`ZEMP_S_ALV_EMP`), reads the Data Element field labels from `SE11`, and builds the ALV object in memory, assigning it to `lo_salv_table` via inline declaration.
* `DATA(lo_functions) = lo_salv_table->get_functions( ).`: Retrieves the ALV functions object.
* `lo_functions->set_all( abap_true ).`: Activates all standard ALV application toolbar buttons (Sort, Filter, Find, Export to Excel/Spreadsheet, Layout management).
* `DATA(lo_display) = lo_salv_table->get_display_settings( ).`: Retrieves the ALV display settings object.
* `lo_display->set_striped_pattern( abap_true ).`: Enables zebra striping (alternating row background colors) for improved readability.
* `lo_display->set_list_header( 'Employee Search & Consolidated Report' ).`: Sets the title appearing directly above the ALV table.
* `DATA(lo_columns) = lo_salv_table->get_columns( ).`: Retrieves the ALV columns master object.
* `lo_columns->set_optimize( abap_true ).`: Automatically calculates and optimizes the width of every column based on the longest data value or header text in each column.
* `DATA(lo_column) = CAST cl_salv_column_table( lo_columns->get_column( 'NET_SALARY' ) ).`: Retrieves the column object for `NET_SALARY` and uses the modern `CAST` operator to downcast it to `CL_SALV_COLUMN_TABLE`, unlocking advanced table column formatting methods.
* `lo_column->set_currency_column( 'CURR_CODE' ).`: Explicitly binds the `CURR_CODE` column as the currency reference for `NET_SALARY`. This ensures that currencies like JPY (0 decimals) or KWD (3 decimals) are formatted perfectly in the ALV grid.
* `lo_salv_table->display( ).`: Takes control of the screen and renders the fully configured ALV grid.
* `CATCH cx_salv_msg INTO DATA(lx_salv_msg). MESSAGE lx_salv_msg->get_text( ) TYPE 'E'.`: Catches general ALV factory errors, extracts the error text, and outputs it as an Error message.
* `CATCH cx_salv_not_found INTO DATA(lx_not_found). MESSAGE lx_not_found->get_text( ) TYPE 'E'.`: Catches errors occurring if a requested column name (e.g., `NET_SALARY`) is misspelled or missing from the table structure.

### Selection Screen Definition
* `SELECTION-SCREEN BEGIN OF BLOCK b1 WITH FRAME TITLE TEXT-001.`: Defines a visual box around the selection parameters with a text symbol title.
* `SELECT-OPTIONS: s_empid FOR zemp_master-emp_id,...`: Generates selection screen input elements allowing single values, ranges, multiple selections, and exclusions for Employee ID, Department ID, Date Joined, and Status.

### Initialization & Start of Selection
* `INITIALIZATION.`: Event triggered immediately when the transaction is launched, before the selection screen is displayed.
* `s_stat-sign = 'I'... APPEND s_stat TO s_stat.`: Pre-populates the Status `SELECT-OPTIONS` with an Inclusion (`I`), Equals (`EQ`) value of 'A' (Active). This saves time for HR Admins who primarily search for active employees.
* `START-OF-SELECTION.`: Event triggered when the user clicks Execute (`F8`).
* `DATA(lo_search_manager) = NEW lcl_employee_search( ).`: Instantiates the search manager class using the modern `NEW` operator.
* `lo_search_manager->get_data( it_empid = s_empid[] ... ).`: Passes the internal range tables (`s_empid[]`) from the selection screen into the data retrieval method.
* `lo_search_manager->display_alv( ).`: Calls the method to render the ALV grid.

---
*End of Phase 5 Deliverable. Awaiting stakeholder approval to proceed to Phase 6.*
