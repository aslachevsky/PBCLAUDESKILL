$PBExportHeader$nvo_design_standards.sru
forward
global type nvo_design_standards from nonvisualobject
end type
end forward

global type nvo_design_standards from nonvisualobject
end type
global nvo_design_standards nvo_design_standards

forward prototypes
public subroutine of_init ()
public function long of_get_color (string as_color_name)
public function string of_get_font_name ()
public function integer of_get_font_size (string as_element_type)
public function integer of_get_control_height (string as_control_type)
public function integer of_get_control_width (string as_control_type)
public function boolean of_apply_window_style (window aw_window)
public function boolean of_apply_button_style (commandbutton acb_button)
public function boolean of_apply_singlelineedit_style (singlelineedit asle_edit)
public function boolean of_apply_multilineedit_style (multilineedit amle_edit)
public function boolean of_apply_statictext_style (statictext ast_text)
public function boolean of_apply_datawindow_style (datawindow adw_dw)
end prototypes

type variables
long il_color_primary = 11233049
long il_color_secondary = 8222060
long il_color_success = 4564776
long il_color_warning = 508415
long il_color_danger = 4535772
long il_color_info = 12100119
long il_color_light = 16447992
long il_color_dark = 2696481
long il_color_border = 14341326
long il_color_background = 16777215
long il_color_text_primary = 2696481
long il_color_text_secondary = 8222060
long il_color_disabled = 13158600
long il_color_protected = 13431551
long il_color_hover = 9522698
string is_font_name = "Segoe UI"
string is_font_mono = "Consolas"
integer ii_font_size_base = 10
integer ii_font_size_small = 9
integer ii_font_size_large = 12
integer ii_font_size_title = 14
integer ii_font_size_header = 11
integer ii_field_height = 88
integer ii_field_height_tall = 320
integer ii_field_width_small = 400
integer ii_field_width_medium = 720
integer ii_field_width_large = 1200
integer ii_field_width_xlarge = 2000
integer ii_button_height = 112
integer ii_button_width_small = 240
integer ii_button_width_normal = 400
integer ii_button_width_large = 600
integer ii_margin = 40
integer ii_margin_large = 80
integer ii_padding = 20
integer ii_spacing = 60
integer ii_border_width = 4
boolean ib_3dlook = true
integer ii_window_min_width = 2400
integer ii_window_min_height = 1600
integer ii_logo_width = 600
integer ii_logo_height = 200
integer ii_logo_position_x = 40
integer ii_logo_position_y = 40
end variables

public subroutine of_init ();
end subroutine

public function long of_get_color (string as_color_name);long ll_return
ll_return = 16777215

choose case lower(as_color_name)
	case "primary"
		ll_return = il_color_primary
	case "secondary"
		ll_return = il_color_secondary
	case "success"
		ll_return = il_color_success
	case "warning"
		ll_return = il_color_warning
	case "danger"
		ll_return = il_color_danger
	case "info"
		ll_return = il_color_info
	case "light"
		ll_return = il_color_light
	case "dark"
		ll_return = il_color_dark
	case "border"
		ll_return = il_color_border
	case "background"
		ll_return = il_color_background
	case "text_primary"
		ll_return = il_color_text_primary
	case "text_secondary"
		ll_return = il_color_text_secondary
	case "disabled"
		ll_return = il_color_disabled
	case "protected"
		ll_return = il_color_protected
	case "hover"
		ll_return = il_color_hover
end choose

return ll_return
end function

public function string of_get_font_name ();return is_font_name
end function

public function integer of_get_font_size (string as_element_type);integer li_return
li_return = ii_font_size_base

choose case lower(as_element_type)
	case "small"
		li_return = ii_font_size_small
	case "large"
		li_return = ii_font_size_large
	case "title"
		li_return = ii_font_size_title
	case "header"
		li_return = ii_font_size_header
	case else
		li_return = ii_font_size_base
end choose

return li_return
end function

public function integer of_get_control_height (string as_control_type);integer li_return
li_return = ii_field_height

choose case lower(as_control_type)
	case "button"
		li_return = ii_button_height
	case "field_tall"
		li_return = ii_field_height_tall
	case else
		li_return = ii_field_height
end choose

return li_return
end function

public function integer of_get_control_width (string as_control_type);integer li_return
li_return = ii_field_width_medium

choose case lower(as_control_type)
	case "small"
		li_return = ii_field_width_small
	case "large"
		li_return = ii_field_width_large
	case "xlarge"
		li_return = ii_field_width_xlarge
	case else
		li_return = ii_field_width_medium
end choose

return li_return
end function

public function boolean of_apply_window_style (window aw_window);aw_window.BackColor = il_color_background
aw_window.ControlMenu = true
return true
end function

public function boolean of_apply_button_style (commandbutton acb_button);acb_button.Height = ii_button_height
return true
end function

public function boolean of_apply_singlelineedit_style (singlelineedit asle_edit);asle_edit.Height = ii_field_height
asle_edit.BackColor = il_color_background
asle_edit.TextColor = il_color_text_primary
if ib_3dlook then
	asle_edit.BorderStyle = StyleLowered!
else
	asle_edit.BorderStyle = StyleBox!
end if
return true
end function

public function boolean of_apply_multilineedit_style (multilineedit amle_edit);amle_edit.Height = ii_field_height_tall
amle_edit.BackColor = il_color_background
amle_edit.TextColor = il_color_text_primary
if ib_3dlook then
	amle_edit.BorderStyle = StyleLowered!
else
	amle_edit.BorderStyle = StyleBox!
end if
return true
end function

public function boolean of_apply_statictext_style (statictext ast_text);ast_text.TextColor = il_color_text_primary
return true
end function

public function boolean of_apply_datawindow_style (datawindow adw_dw);
if adw_dw.DataObject <> "" then
	adw_dw.Object.DataWindow.Color = string(il_color_background)
end if

return true
end function
