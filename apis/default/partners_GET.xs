// Return list of accountability partners for the authenticated user
query partners verb=GET {
  api_group = "Default"
  auth = "user"

  input {
  }

  stack {
    db.query accountability_partners {
      where = ($db.accountability_partners.user_id == $auth.id || $db.accountability_partners.partner_id == $auth.id) && $db.accountability_partners.status == "accepted"
      return = {type: "list"}
    } as $partners
  
    // Enrich partner records with basic user info when available
    foreach ($partners) {
      each as $p {
        conditional {
          if ($p.partner_id != null && $p.partner_id > 0) {
            db.get user {
              field_name = "id"
              field_value = $p.partner_id
            } as $partner_user
          
            var.update $p {
              value = $p|set:"partner_user":$partner_user
            }
          }
        
          elseif ($p.user_id != null && $p.user_id > 0) {
            db.get user {
              field_name = "id"
              field_value = $p.user_id
            } as $owner_user
          
            var.update $p {
              value = $p|set:"owner_user":$owner_user
            }
          }
        }
      }
    }
  }

  response = $partners
}