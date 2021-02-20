class NotifyUserMailer < ApplicationMailer

	 def pending_user(pending_user_id, administrator_id)
 		 @user = User.find(pending_user_id)
 		 @administrator = User.find(administrator_id)
 		 mail to: @administrator.email, subject: "#{t('.new_user_pending')}"
 	end

end
