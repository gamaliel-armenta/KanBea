using FlowDesk.Api.Data;
using FlowDesk.Api.Models;
using Microsoft.Extensions.Caching.Memory;

namespace FlowDesk.Api.Services;

public sealed class MetricsService(MetricsRepository repository, IMemoryCache cache)
{
    private const string CacheKey = "flowdesk:metrics:v1";
    private static readonly TimeSpan CacheTtl = TimeSpan.FromMinutes(5);

    public async Task<MetricsSnapshot> GetAsync(CancellationToken cancellationToken = default)
    {
        if (cache.TryGetValue<MetricsSnapshot>(CacheKey, out var cached) && cached is not null)
        {
            return cached;
        }

        var snapshot = await repository.LoadAsync(cancellationToken);
        cache.Set(CacheKey, snapshot, CacheTtl);
        return snapshot;
    }
}
