// Create a new user and return auth token
query "auth/signup" verb=POST {
  api_group = "auth"

  input {
    // Optional display name
    text name? filters=trim
  
    // User email
    email email filters=trim|lower {
      sensitive = true
    }
  
    // User password
    password password {
      sensitive = true
    }
  }

  stack {
    db.get user {
      field_name = "email"
      field_value = $input.email
    } as $existing
  
    precondition ($existing == null) {
      error_type = "accessdenied"
      error = "This account is already in use."
    }
  
    db.add user {
      data = {
        created_at: "now"
        name      : $input.name
        email     : $input.email
        password  : $input.password
        is_active : true
      }
    } as $user
  
    // User signup debug log
    // Avoid logging raw password or hash; only non-sensitive metadata
    debug.log {
      value = {
        event               : "user_created"
        user_id             : $user.id
        email               : $user.email
        password_hash_length: $user.password|strlen
      }
    }
  
    security.create_auth_token {
      table = "user"
      extras = {}
      expiration = 86400
      id = $user.id
    } as $authToken
  }

  response = {
    authToken: $authToken
    user     : {id: $user.id, name: $user.name, email: $user.email}
  }
}