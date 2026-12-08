on run
	set picked to choose file with prompt "Chọn ảnh cần nén (giữ ⌘ để chọn nhiều tấm):" with multiple selections allowed
	xuLy(picked)
end run

on open dropped
	xuLy(dropped)
end open

on xuLy(items_)
	set fmtChoice to choose from list {"JPEG (.jpg)", "PNG (.png)", "HEIC (.heic)", "Giữ nguyên đuôi"} with title "Nén ảnh hàng loạt" with prompt "Định dạng:" default items {"JPEG (.jpg)"}
	if fmtChoice is false then return
	set fmtChoice to item 1 of fmtChoice
	if fmtChoice starts with "JPEG" then
		set fmt to "jpeg"
	else if fmtChoice starts with "PNG" then
		set fmt to "png"
	else if fmtChoice starts with "HEIC" then
		set fmt to "heic"
	else
		set fmt to "giu"
	end if
	set sizeChoice to choose from list {"Nhỏ (640px)", "Trung bình (1280px)", "Lớn (1920px)", "Kích cỡ thực"} with title "Nén ảnh hàng loạt" with prompt "Kích cỡ hình ảnh:" default items {"Nhỏ (640px)"}
	if sizeChoice is false then return
	set sizeChoice to item 1 of sizeChoice
	if sizeChoice starts with "Nhỏ" then
		set maxd to "640"
	else if sizeChoice starts with "Trung" then
		set maxd to "1280"
	else if sizeChoice starts with "Lớn" then
		set maxd to "1920"
	else
		set maxd to "0"
	end if
	set scriptPath to POSIX path of (path to resource "nen.sh")
	set cmd to quoted form of scriptPath & " " & fmt & " " & maxd
	repeat with i in items_
		set cmd to cmd & " " & quoted form of POSIX path of i
	end repeat
	set result_ to do shell script cmd
	display dialog result_ & return & return & "Ảnh mới nằm trong thư mục \"Đã nén\" cạnh ảnh gốc." with title "Xong" buttons {"OK"} default button 1
end xuLy
