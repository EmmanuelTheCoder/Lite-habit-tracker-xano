query "auth/me" verb=GET {
  api_group = "auth"
  auth = "user"

  input {
  }

  stack {
    db.get user {
      field_name = "id"
      field_value = $auth.id
    } as $user
  
    precondition ($user != null) {
      error_type = "notfound"
      error = "User not found"
    }
  }

  response = {
    id        : $user.id
    name      : $user.name
    email     : $user.email
    created_at: $user.created_at
  }
}