$PBExportHeader$u_dw.sru
forward
global type u_dw from datawindow
end type
end forward

global type u_dw from datawindow
int Width=2000
int Height=1200
long BackColor=16777215
long TextColor=2696481
end type
global u_dw u_dw

forward prototypes
public subroutine of_apply_style ()
public subroutine of_set_readonly (boolean ab_readonly)
public subroutine of_clear ()
end prototypes

event constructor;

of_apply_style()

end event

public subroutine of_apply_style ()

nvo_design_standards lnvo
lnvo = create nvo_design_standards

if this.DataObject <> "" then
	this.Object.DataWindow.Color = string(lnvo.of_get_color("background"))
end if

destroy lnvo

end subroutine

public subroutine of_set_readonly (boolean ab_readonly)

if ab_readonly then
	this.Object.DataWindow.ReadOnly = "yes"
else
	this.Object.DataWindow.ReadOnly = "no"
end if

end subroutine

public subroutine of_clear ()

this.Reset()
this.SetRedraw(true)

end subroutine

