import { unitSelectorGrid } from "../../../shared/styles/styles";

const skeletonLength = 8;

function UnitSkeleton() {
  return (
    <div className={unitSelectorGrid}>
      {[...Array(skeletonLength)].map((_, i) => (
        <div
          key={i}
          className="h-20 animate-pulse rounded-xl bg-zinc-200 dark:bg-zinc-800"
        />
      ))}
    </div>
  );
}

export default UnitSkeleton;
