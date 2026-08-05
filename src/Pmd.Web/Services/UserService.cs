using Microsoft.EntityFrameworkCore;
using Pmd.Web.Data;

namespace Pmd.Web.Services;

public interface IUserService
{
    Task<AppUser?> AuthenticateAsync(string username, string password);
}

public class UserService : IUserService
{
    private readonly AppDbContext _db;

    public UserService(AppDbContext db) => _db = db;

    /// <summary>
    /// !! LAB ONLY !! Compares plain-text passwords, because the seed file has to
    /// stay readable. A real app uses ASP.NET Core Identity, which stores a
    /// PBKDF2 hash and never sees the password again after registration.
    /// </summary>
    public async Task<AppUser?> AuthenticateAsync(string username, string password)
    {
        var matches = await _db.Users
            .FromSqlInterpolated(
                $"SELECT Username, Role FROM dbo.Users WHERE Username = {username} AND Password = {password}")
            .ToListAsync();

        return matches.FirstOrDefault();
    }
}
